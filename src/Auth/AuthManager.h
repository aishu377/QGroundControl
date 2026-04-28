#pragma once
#include <QObject>
#include <QString>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QtQml/QQmlEngine>

class AuthManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool    isLoggedIn READ isLoggedIn NOTIFY loginStatusChanged)
    Q_PROPERTY(QString token      READ token      NOTIFY tokenChanged)

public:
    static AuthManager* instance();
    static AuthManager* create(QQmlEngine*, QJSEngine*) { return instance(); }

    bool    isLoggedIn() const { return _isLoggedIn; }
    QString token()      const { return _jwtToken; }
    QString currentUserId() const { return _pendingPhone; }

    Q_INVOKABLE void sendOtp(const QString& phoneNumber);
    Q_INVOKABLE void verifyOtp(const QString& phoneNumber, const QString& otp);
    Q_INVOKABLE void launchQGC();

    Q_INVOKABLE void setEmail(const QString& email);
    Q_INVOKABLE void setName(const QString& name);

signals:
    void otpSent();
    void loginSuccess(const QString& phoneNumber);
    void loginFailed(const QString& reason);
    void loginStatusChanged();
    void tokenChanged();
    void qgcLaunched();
    void userPhoneReady(const QString& phoneNumber);

private:
    explicit AuthManager(QObject* parent = nullptr);
    static AuthManager*    _instance;
    QNetworkAccessManager* _networkManager;
    QString                _generatedOtp;
    QString                _pendingPhone;
    QString                _pendingEmail;
    QString                _pendingName;
    QString                _jwtToken;
    bool                   _isLoggedIn = false;

    QString generateOtp();
    void    sendViaSms(const QString& phone, const QString& otp);
};