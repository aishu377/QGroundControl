#pragma once
 
#include <QObject>
#include <QVariantList>
#include <QString>
#include <QNetworkAccessManager>
#include <QNetworkReply>
 
class FlightLogManager : public QObject
{
    Q_OBJECT
 
    Q_PROPERTY(QVariantList serverLogs   READ serverLogs   NOTIFY serverLogsChanged)
    Q_PROPERTY(bool         loading      READ loading      NOTIFY loadingChanged)
    Q_PROPERTY(QString      errorMessage READ errorMessage NOTIFY errorMessageChanged)
 
public:
    explicit FlightLogManager(QObject* parent = nullptr);
 
    static FlightLogManager* instance() {
        static FlightLogManager inst;
        return &inst;
    }
 
    QVariantList serverLogs()   const { return m_serverLogs; }
    bool         loading()      const { return m_loading; }
    QString      errorMessage() const { return m_errorMessage; }
 
    Q_INVOKABLE void fetchServerLogs(const QString& jwtToken);
 
    Q_INVOKABLE void clearServerLogs();
 
signals:
    void serverLogsChanged();
    void loadingChanged();
    void errorMessageChanged();
 
private slots:
    void _onReplyFinished(QNetworkReply* reply);
 
private:
    QNetworkAccessManager* m_nam;
    QVariantList           m_serverLogs;
    bool                   m_loading      = false;
    QString                m_errorMessage;
 
    void _setLoading(bool v);
    void _setError(const QString& msg);
 
    static const QString BASE_URL;
};