#ifndef FULLLABCACHESRECORDED_H
#define FULLLABCACHESRECORDED_H

#include "requestor.h"
#include "sqlitestorage.h"
#include "replaceimageintext.h"

#include <QtQml>

class FullLabCachesRecorded : public Requestor
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QString userName READ userName WRITE setUserName NOTIFY userNameChanged)

public:
    explicit  FullLabCachesRecorded(Requestor *parent = nullptr);
    ~FullLabCachesRecorded() override;

    Q_INVOKABLE void sendRequest(QList<QString> geocodes , QList<bool> cachesLists , SQLiteStorage *sqliteStorage);
    Q_INVOKABLE void updateReplaceImageInText(ReplaceImageInText *replace);
    void parseJson(const QJsonDocument &dataJsonDoc) override;

    QString userName() const;
    void  setUserName(QString &m_userName);

signals:
    void userNameChanged();

private :
    ReplaceImageInText* m_replaceImageInText;
    QList<bool> m_cachesLists;    
    SQLiteStorage *m_sqliteStorage;
    QString m_userName;
    QNetworkAccessManager *m_manager{nullptr};
    QMap<QNetworkReply*, QString> m_replytoid;
    const QByteArray userAgent = "Mozilla/5.0 (Windows NT 6.1; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/62.0.3202.94 Safari/537.36";
};

#endif // FULLLABCACHESRECORDED_H
