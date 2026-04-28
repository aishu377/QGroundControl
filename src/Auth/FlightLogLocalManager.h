#pragma once

#include <QObject>
#include <QVariantList>
#include <QDateTime>
#include <QString>

/**
 * FlightLogLocalManager
 * ---------------------
 * Records flight session events (connect, arm, disarm, disconnect) to a local
 * JSON log file under QStandardPaths::AppDataLocation/CropXplore/flight_logs.json
 *
 * Exposes the last 10 log entries to QML via a Q_PROPERTY.
 * No backend / server involved.
 */
class FlightLogLocalManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantList recentLogs READ recentLogs NOTIFY recentLogsChanged)

public:
    explicit FlightLogLocalManager(QObject* parent = nullptr);
    static FlightLogLocalManager* instance() {       
        static FlightLogLocalManager inst;
        return &inst;
    }
    /// Returns last 10 log entries as a list of QVariantMap
    /// Keys: id, timestamp, event, vehicleId, details
    QVariantList recentLogs() const { return m_recentLogs; }

    Q_INVOKABLE void recordEvent(const QString& event,
                                  const QString& vehicleId = QString(),
                                  const QString& details   = QString());

    Q_INVOKABLE void refreshLogs();

signals:
    void recentLogsChanged();

private:
    QString     m_logFilePath;
    QVariantList m_recentLogs;

    void    _ensureLogFile();
    void    _loadRecentLogs();
    QString _logFilePath_() const { return m_logFilePath; }
};
