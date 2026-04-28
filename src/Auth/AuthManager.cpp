#include "AuthManager.h"
#include <QRandomGenerator>
#include <QDebug>
#include <QProcess>
#include <QFileInfo>
#include <QNetworkRequest>
#include <QNetworkReply>
#include <QJsonDocument>
#include <QJsonObject>
#include <QUrl>
 
AuthManager* AuthManager::_instance = nullptr;
 
AuthManager* AuthManager::instance()
{
    if (!_instance)
        _instance = new AuthManager();
    return _instance;
}
 
AuthManager::AuthManager(QObject* parent)
    : QObject(parent)
    , _networkManager(new QNetworkAccessManager(this))
{
}
 
QString AuthManager::generateOtp()
{
    int otp = QRandomGenerator::global()->bounded(100000, 999999);
    return QString::number(otp);
}
 
// ── Send OTP ──────────────────────────────────────────────────────────────────
// Calls the CropXplore server to send OTP via email/SMS
void AuthManager::sendOtp(const QString& phoneNumber)
{
    _pendingPhone = phoneNumber;
 
    QNetworkRequest request(QUrl("http://49.249.61.246:1204/api/auth/send-otp"));
    request.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");
 
    QJsonObject body;
    body["phone"] = phoneNumber;
    body["email"] = _pendingEmail.isEmpty() ? "aishwarya@cropxplore.com" : _pendingEmail;
 
    QNetworkReply* reply = _networkManager->post(request, QJsonDocument(body).toJson());
 
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        reply->deleteLater();
 
        if (reply->error() != QNetworkReply::NoError) {
            qWarning() << "[AuthManager] sendOtp network error:" << reply->errorString();
            // Fall back to local OTP in dev mode
            _generatedOtp = generateOtp();
            qDebug() << "[CropXplore] DEV MODE fallback OTP:" << _generatedOtp;
            emit otpSent();
            return;
        }
 
        QJsonObject resp = QJsonDocument::fromJson(reply->readAll()).object();
        if (resp["ok"].toBool()) {
            // Server sent the OTP — check for debug_otp in dev/mock mode
            if (resp.contains("debug_otp")) {
                _generatedOtp = resp["debug_otp"].toString();
                qDebug() << "[AuthManager] Server mock OTP:" << _generatedOtp;
            }
            qDebug() << "[AuthManager] OTP sent via server for" << _pendingPhone;
            emit otpSent();
        } else {
            QString err = resp["error"].toString("Failed to send OTP");
            qWarning() << "[AuthManager] sendOtp error:" << err;
            emit loginFailed(err);
        }
    });
}
 
// ── Verify OTP ────────────────────────────────────────────────────────────────
// Calls the server to verify OTP and get JWT token
void AuthManager::verifyOtp(const QString& phoneNumber, const QString& otp)
{
    if (phoneNumber != _pendingPhone) {
        emit loginFailed("Phone number mismatch.");
        return;
    }
 
    QNetworkRequest request(QUrl("http://49.249.61.246:1204/api/auth/verify-otp"));
    request.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");
 
    QJsonObject body;
    body["phone"] = phoneNumber;
    body["otp"]   = otp;
    body["name"]  = _pendingName.isEmpty() ? "Pilot" : _pendingName;
 
    QNetworkReply* reply = _networkManager->post(request, QJsonDocument(body).toJson());
 
    connect(reply, &QNetworkReply::finished, this, [this, phoneNumber, otp, reply]() {
        reply->deleteLater();
 
        if (reply->error() != QNetworkReply::NoError) {
            qWarning() << "[AuthManager] verifyOtp network error:" << reply->errorString();
 
            // Fall back to local verification if server unreachable
            if (!_generatedOtp.isEmpty() && otp == _generatedOtp) {
                qDebug() << "[AuthManager] DEV MODE local OTP fallback — no JWT";
                _isLoggedIn = true;
                emit loginStatusChanged();
                emit loginSuccess(phoneNumber);
                emit userPhoneReady(phoneNumber);
            } else {
                emit loginFailed("Server unreachable. Please check your connection.");
            }
            return;
        }
 
        QJsonObject resp = QJsonDocument::fromJson(reply->readAll()).object();
 
        if (resp["ok"].toBool()) {
            // Store JWT token
            _jwtToken = resp["token"].toString();
            qDebug() << "[AuthManager] Login success. JWT token received.";
 
            _isLoggedIn = true;
            emit tokenChanged();
            emit loginStatusChanged();
            emit loginSuccess(phoneNumber);
            emit userPhoneReady(phoneNumber);
        } else {
            QString err = resp["error"].toString("OTP verification failed.");
            qWarning() << "[AuthManager] verifyOtp failed:" << err;
            emit loginFailed(err);
        }
    });
}
 
// ── Set email (call before sendOtp if available) ──────────────────────────────
void AuthManager::setEmail(const QString& email)
{
    _pendingEmail = email;
}
 
void AuthManager::setName(const QString& name)
{
    _pendingName = name;
}
 
void AuthManager::launchQGC()
{
    QString qgcPath = "D:/Program Files/QGroundControl/bin/QGroundControl.exe";
 
    if (!QFileInfo::exists(qgcPath)) {
        emit loginFailed("QGroundControl not found at: " + qgcPath);
        return;
    }
 
    QProcess::startDetached(qgcPath, QStringList());
    emit qgcLaunched();
}