import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QGroundControl
import QGroundControl.Controls
import QGroundControl.Auth 1.0

Rectangle {
    id:          otpPage
    color:       "#0a0f0d"

    property string phoneNumber: ""
    property var    rootPage:    null

    // "idle" | "verifying" | "success" | "failed"
    property string uiState: "idle"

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

    // ── AuthManager signals ──────────────────────────────────────────────────
    Connections {
        target: AuthManager
        function onLoginSuccess(phone) {
            // OTP correct — switch spinner text to "Authentication Successful"
            otpPage.uiState = "success"
            launchTimer.start()
        }
        function onLoginFailed(reason) {
            // OTP wrong — hide spinner, show error
            loginSpinner.visible = false
            otpPage.uiState      = "failed"
            errorLabel.text      = reason
            shakeAnim.start()
        }
    }

    // After showing success for 1.5s, launch QGC
    Timer {
        id:       launchTimer
        interval: 1500
        repeat:   false
        onTriggered: AuthManager.launchQGC()
    }

    // ── shake on failure ─────────────────────────────────────────────────────
    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: card; property: "x"; to: card.baseX - 10; duration: 50 }
        NumberAnimation { target: card; property: "x"; to: card.baseX + 10; duration: 50 }
        NumberAnimation { target: card; property: "x"; to: card.baseX - 6;  duration: 50 }
        NumberAnimation { target: card; property: "x"; to: card.baseX + 6;  duration: 50 }
        NumberAnimation { target: card; property: "x"; to: card.baseX;      duration: 50 }
    }

    // ── card ─────────────────────────────────────────────────────────────────
    Rectangle {
        id:               card
        anchors.centerIn: parent
        width:            360
        height:           cardContent.implicitHeight + 56
        radius:           16
        color:            "#111a14"
        border.width:     1

        property real baseX: 0
        Component.onCompleted: baseX = x

        border.color: uiState === "failed"  ? "#ef4444"
                    : uiState === "success" ? "#16a34a"
                    : "#1f3328"
        Behavior on border.color { ColorAnimation { duration: 300 } }

        ColumnLayout {
            id:               cardContent
            anchors.centerIn: parent
            width:            parent.width - 56
            spacing:          0

            RowLayout {
                Layout.fillWidth: true; Layout.bottomMargin: 20; spacing: 14
                Rectangle {
                    width: 48; height: 48; radius: 10; color: "#1a2e1f"
                    Image {
                        anchors.fill: parent; anchors.margins: 4
                        source: "qrc:/CropXplore/qml/cropxplore_logo.png"
                        fillMode: Image.PreserveAspectFit; smooth: true; antialiasing: true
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
                    width: 20; height: 20; radius: 10; color: "#1f3328"
                    border.color: "#2d5a3d"; border.width: 1
                    Text { anchors.centerIn: parent; text: "1"; color: "#4d7a5e"; font.pixelSize: 10; font.bold: true }
                }
                Rectangle {
                    width: 20; height: 20; radius: 10; color: "#16a34a"
                    Text { anchors.centerIn: parent; text: "2"; color: "white"; font.pixelSize: 10; font.bold: true }
                }
                Text { text: "VERIFY OTP"; font.pixelSize: 10; font.letterSpacing: 2.5; color: "#4d7a5e"; Layout.leftMargin: 4 }
            }

            Rectangle {
                Layout.fillWidth: true; height: 36; radius: 6
                color: "#0d2018"; border.color: "#1a3d26"; border.width: 1
                Layout.bottomMargin: 18
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                    Rectangle {
                        width: 6; height: 6; radius: 3; color: "#4ade80"
                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.2; duration: 700 }
                            NumberAnimation { to: 1.0; duration: 700 }
                        }
                    }
                    Text { text: "OTP sent to +91 " + phoneNumber; font.pixelSize: 11; color: "#4ade80"; font.letterSpacing: 0.3 }
                }
            }

            Text { text: "Enter 6-digit OTP"; font.pixelSize: 12; color: "#86b89a"; Layout.bottomMargin: 6 }

            Rectangle {
                Layout.fillWidth:    true
                height:              52
                radius:              8
                color:               "#0d1710"
                Layout.bottomMargin: 6
                border.color:        uiState === "failed" ? "#ef4444" : (otpField.activeFocus ? "#16a34a" : "#1f3328")
                border.width:        1
                Behavior on border.color { ColorAnimation { duration: 200 } }

                TextInput {
                    id:                  otpField
                    anchors.fill:        parent
                    anchors.margins:     14
                    color:               "#f0fdf4"
                    font.pixelSize:      22
                    font.bold:           true
                    font.letterSpacing:  10
                    horizontalAlignment: TextInput.AlignHCenter
                    verticalAlignment:   TextInput.AlignVCenter
                    selectionColor:      "#16a34a"
                    inputMethodHints:    Qt.ImhDigitsOnly
                    maximumLength:       6
                    enabled:             uiState === "idle"

                    Text {
                        anchors.centerIn: parent
                        text:    "● ● ● ● ● ●"
                        color:   "#1f3328"
                        font.pixelSize:  14
                        font.letterSpacing: 6
                        visible: parent.text.length === 0
                    }
                }
            }

            Text {
                text:                otpField.text.length + " / 6 digits"
                font.pixelSize:      10
                color:               otpField.text.length === 6 ? "#4ade80" : "#2d5a3d"
                Layout.bottomMargin: 20
            }

            // ── verify button ─────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth:    true
                height:              44
                radius:              8
                Layout.bottomMargin: 16

                color: uiState === "failed"      ? "#7f1d1d"
                     : uiState === "success"     ? "#0d3320"
                     : uiState === "verifying"   ? "#0d2018"
                     : otpField.text.length === 6 ? "#16a34a" : "#0d2018"

                border.color: uiState === "failed"       ? "#f87171"
                            : uiState === "success"      ? "#16a34a"
                            : otpField.text.length === 6 ? "#16a34a" : "#1f3328"
                border.width: 1

                Behavior on color        { ColorAnimation { duration: 250 } }
                Behavior on border.color { ColorAnimation { duration: 250 } }

                // idle
                Text {
                    anchors.centerIn: parent
                    visible:          uiState === "idle"
                    text:             otpField.text.length === 6 ? "Verify & Login" : "Enter OTP First"
                    color:            otpField.text.length === 6 ? "white" : "#2d5a3d"
                    font.pixelSize:   13; font.bold: true; font.letterSpacing: 0.5
                }

                // verifying
                Row {
                    anchors.centerIn: parent; spacing: 10
                    visible: uiState === "verifying"
                    Rectangle {
                        width: 18; height: 18; radius: 9; color: "transparent"
                        border.color: "#16a34a"; border.width: 2
                        Rectangle { width: 9; height: 18; color: "#0d2018"; anchors.right: parent.right }
                        RotationAnimation on rotation { from: 0; to: 360; duration: 800; loops: Animation.Infinite; running: uiState === "verifying" }
                    }
                    Text { text: "Verifying…"; color: "#86b89a"; font.pixelSize: 13; font.bold: true }
                }

                // success
                Row {
                    anchors.centerIn: parent; spacing: 8
                    visible: uiState === "success"
                    Rectangle {
                        width: 20; height: 20; radius: 10; color: "#16a34a"
                        anchors.verticalCenter: parent.verticalCenter
                        Text { anchors.centerIn: parent; text: "✓"; color: "white"; font.pixelSize: 12; font.bold: true }
                    }
                    Text {
                        text:                   "Authentication Successful"
                        color:                  "#4ade80"
                        font.pixelSize:         13; font.bold: true
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                // failed
                Row {
                    anchors.centerIn: parent; spacing: 8
                    visible: uiState === "failed"
                    Text { text: "✕"; color: "#f87171"; font.pixelSize: 16; font.bold: true }
                    Text { text: "Verification Failed"; color: "#f87171"; font.pixelSize: 13; font.bold: true }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled:      uiState === "idle" && otpField.text.length === 6
                    cursorShape:  Qt.PointingHandCursor
                    onClicked: {
                        errorLabel.text      = ""
                        otpPage.uiState      = "verifying"
                        loginSpinner.visible = true
                        spinnerBgRing.requestPaint()
                        spinnerArc.requestPaint()
                        Qt.callLater(function() {
                            Qt.callLater(function() {   // double callLater = 2 frames guaranteed
                                AuthManager.verifyOtp("+91" + phoneNumber, otpField.text)
                            })
                        })
                    }
                }
            }
            Rectangle {
                Layout.fillWidth:    true
                height:              visible ? errorInner.implicitHeight + 20 : 0
                radius:              6
                color:               "#2d0a0a"
                border.color:        "#7f1d1d"
                border.width:        1
                visible:             errorLabel.text !== ""
                Layout.bottomMargin: visible ? 14 : 0
                Behavior on height   { NumberAnimation { duration: 200 } }

                ColumnLayout {
                    id:                     errorInner
                    anchors.left:           parent.left
                    anchors.right:          parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins:        12
                    spacing:                4
                    Text { text: "Authentication Error"; color: "#f87171"; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1 }
                    Text {
                        id:               errorLabel
                        Layout.fillWidth: true
                        wrapMode:         Text.WordWrap
                        color:            "#fca5a5"
                        font.pixelSize:   11
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true; Layout.bottomMargin: 16
                Text { text: "Didn't receive OTP?"; color: "#2d5a3d"; font.pixelSize: 10 }
                Item  { Layout.fillWidth: true }
                Text {
                    text: "Resend"; color: "#4ade80"; font.pixelSize: 10; font.underline: true
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { otpPage.uiState = "idle"; errorLabel.text = ""; otpField.text = ""; AuthManager.sendOtp("+91" + phoneNumber) }
                    }
                }
                Text { text: "  ·  "; color: "#2d5a3d"; font.pixelSize: 10 }
                Text {
                    text: "← Change Number"; color: "#4d7a5e"; font.pixelSize: 10
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (rootPage) {
                                var loader = rootPage.parent
                                loader.source  = ""
                                loader.visible = false
                            }
                        }
                    }
                }
            }

            Text { text: "© 2025 CropXplore Pvt. Ltd.  —  v1.0.0"; font.pixelSize: 9; color: "#2d5a3d"; Layout.alignment: Qt.AlignHCenter }
        }
    }

    // ── Login Spinner Overlay ─────────────────────────────────────────────────
    // Shown immediately on button click.
    // While verifying  → shows spinning arc + "Verifying..."
    // On success       → shows spinning arc + "Authentication Successful" (green)
    // On failure       → hidden, card shows error instead
    Rectangle {
        id:           loginSpinner
        anchors.fill: parent
        color:        "#0a0f0d"
        visible:      false
        z:            200

        onVisibleChanged: {
            if (visible) {
                spinnerBgRing.requestPaint()
                spinnerArc.requestPaint()
            }
        }

        Item {
            anchors.centerIn: parent
            width:  240
            height: 240

            // background ring
            Canvas {
                id:           spinnerBgRing
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.beginPath()
                    ctx.arc(width / 2, height / 2, 95, 0, Math.PI * 2)
                    ctx.strokeStyle = "#1f3328"
                    ctx.lineWidth   = 14
                    ctx.stroke()
                }
            }

            // spinning arc
            Item {
                anchors.fill: parent
                RotationAnimation on rotation {
                    from: 0; to: 360; duration: 1200
                    loops:   Animation.Infinite
                    running: loginSpinner.visible
                }
                Canvas {
                    id:           spinnerArc
                    anchors.fill: parent
                    onPaint: {
                        var ctx        = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        var cx         = width / 2
                        var cy         = height / 2
                        var r          = 95
                        var startAngle = -Math.PI / 2
                        var endAngle   = startAngle + (Math.PI * 2 * 0.78)
                        var grad       = ctx.createLinearGradient(0, 0, width, height)
                        grad.addColorStop(0.0, "#00bcd4")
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

            // Center text — changes based on uiState
            Column {
                anchors.centerIn: parent
                spacing:          8

                // checkmark — only on success
                Rectangle {
                    width:  36; height: 36; radius: 18
                    color:  "#16a34a"
                    visible: uiState === "success"
                    anchors.horizontalCenter: parent.horizontalCenter
                    Text {
                        anchors.centerIn: parent
                        text:             "✓"
                        color:            "white"
                        font.pixelSize:   20
                        font.bold:        true
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text:  uiState === "success" ? "Authentication" : "Verifying..."
                    color: uiState === "success" ? "#4ade80"        : "#86b89a"
                    font.pixelSize:   16
                    font.bold:        true
                    font.letterSpacing: 0.5
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text:    "Successful"
                    color:   "#4ade80"
                    font.pixelSize:   14
                    font.bold:        true
                    visible: uiState === "success"
                }
            }
        }
    }
    // ── End Login Spinner Overlay ─────────────────────────────────────────────
}
