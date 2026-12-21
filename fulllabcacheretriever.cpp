#include "fulllabcacheretriever.h"
#include "fullcache.h"
#include "constants.h"

#include <QNetworkAccessManager>
#include <QNetworkRequest>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QList>
#include <utility>

QString FullLabCacheRetriever::m_tokenTemp = "";

FullLabCacheRetriever::FullLabCacheRetriever(Requestor *parent)
    : Requestor (parent)
    , m_keyImageUrl("")
    , m_userName("")
{
}

FullLabCacheRetriever::~FullLabCacheRetriever()
{
}

void FullLabCacheRetriever::setToken( QString token) {
    m_tokenTemp = token;    
}

void FullLabCacheRetriever::updateStagesIsComplete(QList<QPair<double, double> > coordinatesList, QString token)
{
    //Build url
    QString requestName = "adventures/stages/search";

    // Inform QML we are loading
    setState("loading");

    for (int i = 0; i < coordinatesList.size(); ++i) {

        //Add parameters
        QJsonObject originLocation;
        originLocation.insert("Latitude", coordinatesList[i].first);
        originLocation.insert("Longitude", coordinatesList[i].second);

        QJsonObject stageSearchModel;
        stageSearchModel.insert("Take", 1);
        stageSearchModel.insert("RadiusInMeters", 10);
        stageSearchModel.insert("Origin", originLocation);

        Requestor::sendPostRequest(requestName,stageSearchModel,token);
    }
}

void FullLabCacheRetriever::writeToStorage(SQLiteStorage *sqliteStorage)
{
    sqliteStorage->updateFullCacheColumns(
        "fullcache",
        m_fullCache->geocode(),
        m_fullCache->name(),
        m_fullCache->type(),
        m_fullCache->size(),
        m_fullCache->difficulty(),
        m_fullCache->terrain(),
        m_fullCache->lat(),
        m_fullCache->lon(),
        m_fullCache->found(),
        m_fullCache->own(),
        m_replaceImageInText->replaceUrlImageToPathLabCache(
            m_fullCache->geocode(),
            m_dataJson,
            true
            ),
        QJsonDocument()
        );
}

void FullLabCacheRetriever::deleteToStorage(SQLiteStorage *sqliteStorage)
{
    sqliteStorage->deleteObject("fullcache", m_fullCache->geocode());
    // delete dir of recorded cache images
    m_replaceImageInText->removeDir(m_fullCache->geocode());
}

void FullLabCacheRetriever::sendRequest(QString token)
{
    m_tokenTemp = token;
    //Build url
    QString requestName = "Adventures/" +  m_fullCache->geocode() ;
    qDebug() << "URL(get adventure): " << requestName ;

    // Inform QML we are loading
    setState("loading");
    Requestor::sendLabGetRequest(requestName);
}

void FullLabCacheRetriever::updateFullCache(FullCache *fullCache)
{
    m_fullCache = fullCache;
}

void FullLabCacheRetriever::updateReplaceImageInText(ReplaceImageInText *replace)
{
    m_replaceImageInText = replace;
}

void FullLabCacheRetriever::parseJson(const QJsonDocument &dataJsonDoc){
    if(!dataJsonDoc["AdventureThemes"].isUndefined()) {                     // parse: adventure
        m_dataJson = dataJsonDoc;

        m_fullCache->setName(dataJsonDoc["Title"].toString());
        // coordinates
        QJsonObject loc = dataJsonDoc["Location"].toObject();
        m_fullCache->setLat(loc["Latitude"].toDouble());
        m_fullCache->setLon(loc["Longitude"].toDouble());
        m_fullCache->setRatingsAverage(dataJsonDoc["RatingsAverage"].toDouble());
        m_fullCache->setRatingsTotalCount(dataJsonDoc["RatingsTotalCount"].toDouble());
        m_fullCache->setStagesTotalCount(dataJsonDoc["StagesTotalCount"].toDouble());

        if(dataJsonDoc["OwnerUsername"].toString() == userName()) {
            m_fullCache->setOwn(true);
        } else {
            m_fullCache->setOwn(false);
        }

        if(dataJsonDoc["KeyImageUrlFile"].toString().isEmpty()) {

            m_fullCache->setImageUrl(dataJsonDoc["KeyImageUrl"].toString());  // download image

        } else {
            m_fullCache->setImageUrl(dataJsonDoc["KeyImageUrlFile"].toString());  // load image locally

        }
        m_fullCache->setOwner(dataJsonDoc["OwnerUsername"].toString());
        m_fullCache->setShortDescription(dataJsonDoc["DeepLink"].toString());
        m_keyImageUrl = dataJsonDoc["KeyImageUrl"].toString();

        QString description = "<center><strong>"  + m_fullCache->name() + "</strong></center><br />" +
                              dataJsonDoc["Description"].toString() +
                              "<br /><center><strong>" + m_fullCache->owner() + "</strong></center>";
        m_fullCache->setLongDescription(description);
        if(dataJsonDoc["AdventureType"].toInt() == 0) {
            m_fullCache->setAdventureType("Nonsequential");
        } else {
            m_fullCache->setAdventureType("sequential");
        }
        m_fullCache->setLongDescriptionIsHtml(false);
        m_fullCache->setType("labCache");
        m_fullCache->setSize("Virtuelle");
        m_fullCache->setIsCorrectedCoordinates(false);
        m_fullCache->setToDoLog(false);
        m_fullCache->setRegistered(m_fullCache->checkRegistered());

        // Extracts the list of coordinates for the Lab Cache stages
        QList<QPair<double, double>> coordinatesList;
        QJsonArray stagesArray = m_dataJson["GeocacheSummaries"].toArray();
        for (const QJsonValue &stage : std::as_const(stagesArray))  {
            QJsonObject stageObj = stage.toObject();
            if (stageObj.contains("Location") && stageObj["Location"].isObject()) {
                QJsonObject locationObj = stageObj["Location"].toObject();

                double lat = locationObj["Latitude"].toDouble();
                double lon = locationObj["Longitude"].toDouble();
                coordinatesList.append(qMakePair(lat, lon));
            }
        }        
        updateStagesIsComplete(coordinatesList, m_tokenTemp);  // update stages of lab cache

    }  else {                                                  //parse: Is complete stage?
        // update m_dataJson with "IsComplete"
        QJsonObject Obj = m_dataJson.object();
        QJsonArray summariesArray = Obj["GeocacheSummaries"].toArray();
        for (int i = 0; i < summariesArray.size(); ++i) {
            QJsonObject stageObj = summariesArray[i].toObject();
            if (stageObj["Id"].toString() == dataJsonDoc[0]["stageGuid"].toString()) {
                stageObj.insert("IsComplete", dataJsonDoc[0]["isComplete"].toBool());
                summariesArray.replace(i, stageObj);
                break;
            }
        }
        Obj.insert("GeocacheSummaries", summariesArray);
        m_dataJson.setObject(Obj);

        // stages of lab cache
        QList<QString> listWptsDescription ;
        QList<QString> listWptsName ;
        QList<QString> listWptsIcon ;
        QList<QString> listWptsComment ;
        QList<double> listWptsLat ;
        QList<double> listWptsLon ;
        QList<bool> listWptsIsComplete ;
        listWptsDescription.clear();
        listWptsName.clear();
        listWptsIcon.clear();
        listWptsLat.clear();
        listWptsLon.clear();
        listWptsComment.clear();
        listWptsIsComplete .clear();

        QList<QString> listImagesName ;
        QList<QString> listImagesUrl ;
        listImagesName .clear();
        listImagesUrl.clear();

        QJsonArray stages = m_dataJson["GeocacheSummaries"].toArray();

        for (const QJsonValue &stage: std::as_const(stages))
        {
            listWptsDescription.append(stage["Title"].toString());
            listWptsComment.append(stage["Description"].toString());
            listWptsIsComplete.append(stage["IsComplete"].toBool());
            listWptsName.append(WPT_TYPE_MAP.key(219));
            listWptsIcon.append(WPT_TYPE_ICON_MAP.key(219));
            listImagesName .append(stage["Title"].toString());

            if(stage["stageImageUrlFile"].toString().isEmpty()) {
                listImagesUrl.append(stage["KeyImageUrl"].toString());  // download image

            } else {
                listImagesUrl.append(stage["stageImageUrlFile"].toString());  // load image locally
            }
            qDebug() << "*** imagesName**\n" <<listImagesName ;
            qDebug() << "*** imagesUrl**\n" <<listImagesUrl ;

            QJsonObject v1 ;
            v1 = stage["Location"].toObject();
            listWptsLat.append(v1["Latitude"].toDouble());
            listWptsLon.append(v1["Longitude"].toDouble());

            m_fullCache->setWptsDescription(listWptsDescription);
            m_fullCache->setWptsName(listWptsName);
            m_fullCache->setWptsIcon(listWptsIcon);
            m_fullCache->setWptsLat(listWptsLat);
            m_fullCache->setWptsLon(listWptsLon);
            m_fullCache->setWptsComment(listWptsComment);
            m_fullCache->setImagesName(listImagesName);
            m_fullCache->setImagesUrl(listImagesUrl);
            m_fullCache->setListStagesCount(stages.size());
            m_fullCache->setWptsIsComplete(listWptsIsComplete);
        }

        m_fullCache->setIsCompleted(!listWptsIsComplete.contains(false));  // lab cache completed if all stage is completed
    }
}

/** Getters & Setters **/

QString FullLabCacheRetriever::userName() const
{
    return m_userName;
}

void FullLabCacheRetriever::setUserName(QString &name)
{
    m_userName = name;
    emit userNameChanged();
}




