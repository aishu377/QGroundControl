#pragma once
#include <QObject>
#include <QString>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QtQml/QQmlEngine>

class SyncManager : public QObject
{
    Q_OBJECT
public:
    static SyncManager* instance();
    static SyncManager* create(QQmlEngine*, QJSEngine*) { return instance(); }

    Q_INVOKABLE void syncPendingLogs(const QString& phoneNumber);

signals:
    void syncComplete();
    void syncFailed(const QString& reason);

private:
    explicit SyncManager(QObject* parent = nullptr);
    static SyncManager*    _instance;
    QNetworkAccessManager* _networkManager;
};