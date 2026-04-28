#include "FlightLogManager.h"
 
#include <QNetworkRequest>
#include <QNetworkReply>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QDebug>
#include <QUrl>
 
const QString FlightLogManager::BASE_URL = QStringLiteral("http://49.249.61.246:1204");
 
FlightLogManager::FlightLogManager(QObject* parent)
    : QObject(parent)
    , m_nam(new QNetworkAccessManager(this))
{
    connect(m_nam, &QNetworkAccessManager::finished,
            this,  &FlightLogManager::_onReplyFinished);
}
 
void FlightLogManager::fetchServerLogs(const QString& jwtToken)
{
    if (jwtToken.isEmpty()) {
        _setError("No auth token. Please log in first.");
        return;
    }
 
    _setLoading(true);
    m_errorMessage.clear();
    emit errorMessageChanged();
 
    QNetworkRequest request(QUrl(BASE_URL + "/api/flights"));
    request.setRawHeader("Authorization", ("Bearer " + jwtToken).toUtf8());
    request.setRawHeader("Content-Type",  "application/json");
 
    m_nam->get(request);
 
    qDebug() << "[FlightLogManager] Fetching server logs...";
}
 
void FlightLogManager::_onReplyFinished(QNetworkReply* reply)
{
    reply->deleteLater();
    _setLoading(false);
 
    if (reply->error() != QNetworkReply::NoError) {
        _setError("Network error: " + reply->errorString());
        qWarning() << "[FlightLogManager] Error:" << reply->errorString();
        return;
    }
 
    QByteArray data = reply->readAll();
    QJsonParseError parseError;
    QJsonDocument doc = QJsonDocument::fromJson(data, &parseError);
 
    if (parseError.error != QJsonParseError::NoError) {
        _setError("Invalid response from server.");
        qWarning() << "[FlightLogManager] JSON parse error:" << parseError.errorString();
        return;
    }
 
    QJsonObject root = doc.object();
 
    // Handle auth errors
    if (root.contains("error")) {
        _setError(root["error"].toString());
        return;
    }
 
    QJsonArray logs = root["logs"].toArray();
    m_serverLogs.clear();
 
    int index = 0;
    for (const QJsonValue& val : logs) {
        QJsonObject log = val.toObject();
        QVariantMap entry;
 
        entry["id"]        = QString("SRV-%1").arg(index + 1, 4, 10, QChar('0'));
        entry["timestamp"] = log["started_at"].toString().replace("T", " ").left(19);
        entry["event"]     = "Server Log";
        entry["vehicleId"] = log["pilot_name"].toString().isEmpty() ? "N/A" : log["pilot_name"].toString();
        entry["details"]   = log["duration_label"].toString().isEmpty() ? "N/A" : log["duration_label"].toString();
        entry["filename"]  = log["id"].toString();
        entry["source"]    = "server";
 
        m_serverLogs.append(entry);
        index++;
    }
 
    emit serverLogsChanged();
    qDebug() << "[FlightLogManager] Fetched" << m_serverLogs.size() << "server logs.";
}
 
void FlightLogManager::clearServerLogs()
{
    m_serverLogs.clear();
    emit serverLogsChanged();
}
 
void FlightLogManager::_setLoading(bool v)
{
    if (m_loading != v) {
        m_loading = v;
        emit loadingChanged();
    }
}
 
void FlightLogManager::_setError(const QString& msg)
{
    m_errorMessage = msg;
    emit errorMessageChanged();
    _setLoading(false);
}
 