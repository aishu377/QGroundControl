#include "SyncManager.h"
#include <QNetworkReply>
#include <QSqlDatabase>
#include <QSqlQuery>
#include <QSqlError>
#include <QNetworkRequest>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QDebug>

SyncManager* SyncManager::_instance = nullptr;

SyncManager* SyncManager::instance()
{
    if (!_instance)
        _instance = new SyncManager();
    return _instance;
}

SyncManager::SyncManager(QObject* parent)
    : QObject(parent)
    , _networkManager(new QNetworkAccessManager(this))
{
}

void SyncManager::syncPendingLogs(const QString& phoneNumber)
{
    QSqlDatabase db = QSqlDatabase::database("cropxplore_db");
    QSqlQuery query(db);

    query.prepare(R"(
        SELECT * FROM flight_logs
        WHERE phone = :phone AND status = 'pending'
    )");
    query.bindValue(":phone", phoneNumber);

    if (!query.exec()) {
        emit syncFailed("DB error: " + query.lastError().text());
        return;
    }

    QJsonArray logsArray;
    QList<int> ids;

    while (query.next()) {
        QJsonObject log;
        log["id"]       = query.value("id").toInt();
        log["phone"]    = query.value("phone").toString();
        log["date"]     = query.value("date").toString();
        log["duration"] = query.value("duration").toString();
        log["field"]    = query.value("field").toString();
        log["area"]     = query.value("area").toString();
        logsArray.append(log);
        ids.append(query.value("id").toInt());
    }

    if (logsArray.isEmpty()) {
        emit syncComplete();
        return;
    }

    // POST to your server
    QUrl url("https://your-server.com/api/logs"); // ← replace this
    QNetworkRequest request(url);
    request.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");

    QJsonObject payload;
    payload["phone"] = phoneNumber;
    payload["logs"]  = logsArray;

    QNetworkReply* reply = _networkManager->post(
        request,
        QJsonDocument(payload).toJson()
    );

    connect(reply, &QNetworkReply::finished, this, [this, reply, ids]() {
        if (reply->error() == QNetworkReply::NoError) {
            // Mark logs as synced
            QSqlDatabase db = QSqlDatabase::database("cropxplore_db");
            QSqlQuery update(db);
            for (int id : ids) {
                update.prepare("UPDATE flight_logs SET status='synced' WHERE id=:id");
                update.bindValue(":id", id);
                update.exec();
            }
            emit syncComplete();
        } else {
            emit syncFailed("Sync failed: " + reply->errorString());
        }
        reply->deleteLater();
    });
}