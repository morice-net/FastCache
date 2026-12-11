#include "fulllabcachesrecorded.h"
#include "qjsonarray.h"

#include <QNetworkAccessManager>
#include <QNetworkRequest>
#include <QJsonDocument>
#include <QJsonObject>

FullLabCachesRecorded::FullLabCachesRecorded(Requestor *parent)
    : Requestor (parent)
    , m_userName("")
{
    m_manager = new QNetworkAccessManager(this);  
}

FullLabCachesRecorded::~FullLabCachesRecorded()
{
    m_manager->deleteLater();
}

void FullLabCachesRecorded::updateReplaceImageInText(ReplaceImageInText *replace)
{
    m_replaceImageInText = replace;
}

void FullLabCachesRecorded::sendRequest(QList<QString> geocodes , QList<bool> cachesLists , SQLiteStorage *sqliteStorage)
{   
    m_cachesLists = cachesLists;
    m_sqliteStorage = sqliteStorage;

    for(int i = 0; i < geocodes.length() ; ++i)
    {
        //Build url for get adventure
        QString requestName = "Adventures/" + geocodes[i] ;
        qDebug() << "URL(get adventure): " << requestName ;

        // Inform QML we are loading
        setState("loading");
        Requestor::sendLabGetRequest(requestName);
    }
}

void FullLabCachesRecorded::parseJson(const QJsonDocument &dataJsonDoc)
{    
    QString geocode ;
    QString name;
    QString type = "labCache";
    QString size = "Virtuelle";
    double difficulty = 0;
    double terrain = 0;
    double lat = 0;
    double lon = 0;
    bool found = false;
    bool own = false;

    QString imageUrl;
    QString dynamicLink;

    qDebug() << "adventureLabCache: " << dataJsonDoc ;

    geocode = dataJsonDoc["Id"].toString();
    name = dataJsonDoc["Title"].toString();
    if(dataJsonDoc["OwnerUsername"].toString() == userName()) {
        own = true;
    } else {
        own = false;
    }

    found = dataJsonDoc["IsComplete"].toBool();    
    imageUrl = dataJsonDoc["KeyImageUrl"].toString();
    dynamicLink = dataJsonDoc["DeepLink"].toString();

    QJsonObject v = dataJsonDoc["Location"].toObject();
    lat = v["Latitude"].toDouble();
    lon =v["Longitude"].toDouble();

    m_sqliteStorage->updateFullCacheColumns("fullcache", geocode, name, type, size, difficulty, terrain, lat, lon, found, own,
                                            m_replaceImageInText->replaceUrlImageToPathLabCache(geocode , dataJsonDoc , true) , QJsonDocument());
    m_sqliteStorage->updateListWithGeocode("cacheslists" , m_cachesLists , geocode , false);
    m_sqliteStorage->numberCachesInLists("cacheslists");    
}

/** Getters & Setters **/

QString FullLabCachesRecorded::userName() const
{
    return m_userName;
}

void FullLabCachesRecorded::setUserName(QString &name)
{
    m_userName = name;
    emit userNameChanged();
}




