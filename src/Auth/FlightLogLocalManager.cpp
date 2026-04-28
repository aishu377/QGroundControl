#include "FlightLogLocalManager.h"
 
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonArray>
#include <QJsonObject>
#include <QDebug>
#include <QUuid>
#include <QStandardPaths>
#include <QFileInfo>
#include <QDateTime>
 
FlightLogLocalManager::FlightLogLocalManager(QObject* parent)
    : QObject(parent)
{
    QString localAppData = qEnvironmentVariable("LOCALAPPDATA");
    QString dataDir = localAppData + "/QGroundControl.org/QGroundControl";

    QDir dir(dataDir);
    if (!dir.exists()) {
        dir.mkpath(".");
    }
    m_logFilePath = dataDir + "/cropxplore_flight_logs.json";
    _ensureLogFile();
    _loadRecentLogs();
}
 
void FlightLogLocalManager::_ensureLogFile()
{
    if (!QFile::exists(m_logFilePath)) {
        QFile f(m_logFilePath);
        if (f.open(QIODevice::WriteOnly)) {
            f.write(QJsonDocument(QJsonArray()).toJson());
            f.close();
        }
    }
}
 
void FlightLogLocalManager::_loadRecentLogs()
{
    // Read real QGC tlog files from Documents/QGroundControl/Telemetry/
    QString telemetryPath = QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation)
                            + "/QGroundControl/Telemetry/";

    QDir dir(telemetryPath);
    QFileInfoList files = dir.entryInfoList({"*.tlog", "*.mavlink"}, QDir::Files, QDir::Time | QDir::Reversed);

    m_recentLogs.clear();

    int count = 0;
    for (const QFileInfo &fi : files) {
        if (count >= 10) break;

        QVariantMap entry;
        entry["id"]        = QString("LOG-%1").arg(count + 1, 4, 10, QChar('0'));
        entry["timestamp"] = fi.lastModified().toString("yyyy-MM-dd HH:mm:ss");
        entry["event"]     = "Flight Session";
        entry["vehicleId"] = "1";
        entry["details"]   = QString("%1 KB").arg(fi.size() / 1024);
        entry["filename"]  = fi.fileName();

        m_recentLogs.append(entry);
        count++;
    }

    if (m_recentLogs.isEmpty()) {
        qWarning() << "[FlightLogLocalManager] No tlog files found in:" << telemetryPath;
    }

    emit recentLogsChanged();
}

void FlightLogLocalManager::recordEvent(const QString& event,
                                         const QString& vehicleId,
                                         const QString& details)
{
    qDebug() << "[CropXplore] recordEvent (no-op):" << event << vehicleId << details;
}
 
void FlightLogLocalManager::refreshLogs()
{
    _loadRecentLogs();
}