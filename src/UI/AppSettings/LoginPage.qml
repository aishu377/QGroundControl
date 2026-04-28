import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QGroundControl
import QGroundControl.Controls
import QGroundControl.Auth 1.0

Rectangle {
    id:     loginPage
    color:  "#0a0f0d"

    QGCPalette { id: qgcPal; colorGroupEnabled: true }

    // ── top accent bar ───────────────────────────────────────────────────────
    Rectangle {
        anchors.top:   parent.top
        anchors.left:  parent.left
        anchors.right: parent.right
        height:        3
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.4; color: "#16a34a" }
            GradientStop { position: 0.6; color: "#4ade80" }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    // ── card ─────────────────────────────────────────────────────────────────
    Rectangle {
        id:               card
        anchors.centerIn: parent
        width:            360
        height:           cardContent.implicitHeight + 56
        radius:           16
        color:            "#111a14"
        border.color:     "#1f3328"
        border.width:     1

        ColumnLayout {
            id:               cardContent
            anchors.centerIn: parent
            width:            parent.width - 56
            spacing:          0

            RowLayout {
                Layout.fillWidth:    true
                Layout.bottomMargin: 20
                spacing:             14

                Rectangle {
                    width:  48; height: 48; radius: 10
                    color:  "#1a2e1f"
                    Image {
                        anchors.fill:    parent
                        anchors.margins: 4
                        source:          "qrc:/CropXplore/qml/cropxplore_logo.png"
                        fillMode:        Image.PreserveAspectFit
                        smooth:          true
                        antialiasing:    true
                    }
                }

                ColumnLayout {
                    spacing: 3
                    Text { text: "CropXplore"; font.pixelSize: 22; font.bold: true; font.letterSpacing: 0.5; color: "#f0fdf4" }
                    Text { text: "Drone Operations Platform"; font.pixelSize: 11; color: "#4d7a5e"; font.letterSpacing: 0.3 }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: "#1f3328"; Layout.bottomMargin: 20 }

            RowLayout {
                Layout.fillWidth: true; Layout.bottomMargin: 18; spacing: 8
                Rectangle {
                    width: 20; height: 20; radius: 10; color: "#16a34a"
                    Text { anchors.centerIn: parent; text: "1"; color: "white"; font.pixelSize: 10; font.bold: true }
                }
                Rectangle {
                    width: 20; height: 20; radius: 10; color: "#1f3328"
                    border.color: "#2d5a3d"; border.width: 1
                    Text { anchors.centerIn: parent; text: "2"; color: "#4d7a5e"; font.pixelSize: 10; font.bold: true }
                }
                Text { text: "PILOT LOGIN"; font.pixelSize: 10; font.letterSpacing: 2.5; color: "#4d7a5e"; Layout.leftMargin: 4 }
            }

            Text { text: "Mobile Number"; font.pixelSize: 12; color: "#86b89a"; Layout.bottomMargin: 6 }

            Rectangle {
                Layout.fillWidth:    true
                height:              44
                radius:              8
                color:               "#0d1710"
                border.color:        phoneField.activeFocus ? "#16a34a" : "#1f3328"
                border.width:        1
                Layout.bottomMargin: 6
                Behavior on border.color { ColorAnimation { duration: 150 } }

                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                    Text { text: "+91"; color: "#4ade80"; font.pixelSize: 13; font.bold: true }
                    Rectangle { width: 1; height: 20; color: "#1f3328" }
                    TextInput {
                        id:               phoneField
                        Layout.fillWidth: true
                        color:            "#f0fdf4"
                        font.pixelSize:   14
                        selectionColor:   "#16a34a"
                        inputMethodHints: Qt.ImhDialableCharactersOnly
                        maximumLength:    10
                        validator:        RegularExpressionValidator { regularExpression: /^[6-9][0-9]{0,9}$/ }
                        Text {
                            anchors.fill: parent; text: "XXXXXXXXXX"; color: "#2d5a3d"
                            font.pixelSize: parent.font.pixelSize; visible: parent.text.length === 0
                        }
                    }
                    Text { text: phoneField.text.length + "/10"; color: phoneField.text.length === 10 ? "#4ade80" : "#2d5a3d"; font.pixelSize: 10 }
                }
            }

            Text { text: "Enter your 10-digit registered mobile number"; font.pixelSize: 10; color: "#2d5a3d"; Layout.bottomMargin: 20 }

            Rectangle {
                Layout.fillWidth:    true
                height:              44
                radius:              8
                Layout.bottomMargin: 16
                color:               phoneField.text.length >= 10 ? "#16a34a" : "#0d2018"
                border.color:        phoneField.text.length >= 10 ? "#16a34a" : "#1f3328"
                border.width:        1
                Behavior on color        { ColorAnimation { duration: 200 } }
                Behavior on border.color { ColorAnimation { duration: 200 } }

                Text {
                    anchors.centerIn: parent
                    text:             phoneField.text.length >= 10 ? "Send OTP via SMS" : "Enter Mobile Number"
                    color:            phoneField.text.length >= 10 ? "white" : "#2d5a3d"
                    font.pixelSize:   13; font.bold: true; font.letterSpacing: 0.5
                }

                MouseArea {
                    anchors.fill: parent
                    enabled:      phoneField.text.length >= 10
                    cursorShape:  Qt.PointingHandCursor
                    onClicked: {
                        errorLabel.text     = ""
                        AuthManager.setEmail("aishwarya@cropxplore.com")
                        AuthManager.setName("Pilot")
                        AuthManager.sendOtp("+91" + phoneField.text)
                        pageLoader.source   = "qrc:/CropXplore/qml/OtpPage.qml"
                        pageLoader.visible  = true
                        pageLoader.item.phoneNumber = phoneField.text
                        pageLoader.item.rootPage    = loginPage
                    }
                }
            }

            Text {
                id:                  errorLabel
                Layout.fillWidth:    true
                wrapMode:            Text.WordWrap
                color:               "#f87171"
                font.pixelSize:      11
                visible:             text !== ""
                Layout.bottomMargin: visible ? 12 : 0
            }

            Text { text: "© 2025 CropXplore Pvt. Ltd.  —  v1.0.0"; font.pixelSize: 9; color: "#2d5a3d"; Layout.alignment: Qt.AlignHCenter }
        }
    }

    // ── page loader ───────────────────────────────────────────────────────────
    Loader { id: pageLoader; anchors.fill: parent; visible: false }

    // ── loading overlay ───────────────────────────────────────────────────────
    Rectangle {
        id:           loadingState
        anchors.fill: parent
        color:        "#0a0f0d"
        visible:      false
        z:            100

        Item {
            anchors.centerIn: parent
            width:  220
            height: 220

            Canvas {
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.beginPath()
                    ctx.arc(width/2, height/2, 90, 0, Math.PI * 2)
                    ctx.strokeStyle = "#1f3328"
                    ctx.lineWidth   = 14
                    ctx.stroke()
                }
            }

            Item {
                anchors.fill: parent
                RotationAnimation on rotation {
                    from: 0; to: 360; duration: 1200
                    loops: Animation.Infinite
                    running: loadingState.visible
                }
                Canvas {
                    anchors.fill: parent
                    onPaint: {
                        var ctx        = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        var cx         = width / 2
                        var cy         = height / 2
                        var r          = 90
                        var startAngle = -Math.PI / 2
                        var endAngle   = startAngle + (Math.PI * 2 * 0.78)
                        var grad       = ctx.createLinearGradient(0, 0, width, height)
                        grad.addColorStop(0.0, "#4ade80")
                        grad.addColorStop(0.5, "#16a34a")
                        grad.addColorStop(1.0, "#4ade80")
                        ctx.beginPath()
                        ctx.arc(cx, cy, r, startAngle, endAngle)
                        ctx.strokeStyle = grad
                        ctx.lineWidth   = 14
                        ctx.lineCap     = "round"
                        ctx.stroke()
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                text:             "Loading..."
                color:            "#86b89a"
                font.pixelSize:   18
                font.bold:        true
                font.letterSpacing: 1
            }
        }
    }

    // ── functions ─────────────────────────────────────────────────────────────
    function showLoading(msg) {
        loadingState.visible = true
    }
}