#ifndef FULLLABCACHERETRIEVER_H
#define FULLLABCACHERETRIEVER_H

#include "requestor.h"
#include "fullcache.h"
#include "sqlitestorage.h"
#include "replaceimageintext.h"

#include <QNetworkReply>

class FullCache;
class FullLabCacheRetriever : public Requestor
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QString userName READ userName WRITE setUserName NOTIFY userNameChanged)

public:
    explicit  FullLabCacheRetriever(Requestor *parent = nullptr);
    ~FullLabCacheRetriever() override;

    Q_INVOKABLE void sendRequest(QString token);
    Q_INVOKABLE void updateFullCache(FullCache *fullCache);
    Q_INVOKABLE  void parseJson(const QJsonDocument &dataJsonDoc) override;    
    Q_INVOKABLE void writeToStorage(SQLiteStorage *sqliteStorage);
    Q_INVOKABLE void deleteToStorage(SQLiteStorage *sqliteStorage);
    Q_INVOKABLE void updateReplaceImageInText(ReplaceImageInText *replace);
    Q_INVOKABLE void setToken(QString token);

    QString userName() const;
    void  setUserName(QString &m_userName);

signals:
    void userNameChanged();

private:
    FullCache *m_fullCache;
    QJsonDocument m_dataJson;
    QString m_keyImageUrl;    
    QString m_userName;
    ReplaceImageInText* m_replaceImageInText ;
    static QString m_tokenTemp;  // static important
    void updateStagesIsComplete(QList<QPair<double, double>> coordinatesList, QString token);
};

#endif // FULLLABCACHERETRIEVER_H
