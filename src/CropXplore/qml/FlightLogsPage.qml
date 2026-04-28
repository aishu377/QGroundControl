import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QGroundControl.Auth

Rectangle {
    id: root
    color: "#222222"

    // JWT token — set this from your AuthManager after login
    // e.g. root.jwtToken = AuthManager.token
    property string jwtToken: AuthManager.token

    // Merge local + server logs into one list
    property var allLogs: {
        var combined = []
        var local = FlightLogLocalManager.recentLogs
        for (var i = 0; i < local.length; i++) {
            var entry = local[i]
            entry["source"] = "local"
            combined.push(entry)
        }
        var server = FlightLogManager.serverLogs
        for (var j = 0; j < server.length; j++) {
            combined.push(server[j])
        }
        return combined
    }

    Component.onCompleted: {
        FlightLogLocalManager.refreshLogs()
    }

    // ── Header ────────────────────────────────────────────────────────────────
    Rectangle {
        id: header
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: 48
        color: "#2b2b2b"

        RowLayout {
            anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
            spacing: 8

            Text {
                text: "Flight Logs"
                font.pixelSize: 16
                font.bold: true
                color: "#ffffff"
                Layout.fillWidth: true
            }

            // Loading indicator
            Text {
                visible: FlightLogManager.loading
                text: "Fetching..."
                font.pixelSize: 11
                color: "#4fc3f7"
            }

            // Error message
            Text {
                visible: FlightLogManager.errorMessage !== ""
                text: FlightLogManager.errorMessage
                font.pixelSize: 10
                color: "#ef5350"
                Layout.maximumWidth: 200
                elide: Text.ElideRight
            }

            Text {
                text: "Local + Server"
                font.pixelSize: 11
                color: "#8c8c8c"
            }

            // Refresh local logs
            Rectangle {
                width: 80; height: 28
                radius: 3
                color: refreshMouse.containsMouse ? "#4a4a4a" : "#3a3a3a"
                border.color: "#5a5a5a"; border.width: 1
                Text {
                    anchors.centerIn: parent
                    text: "Refresh"
                    font.pixelSize: 12
                    color: "#ffffff"
                }
                MouseArea {
                    id: refreshMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: FlightLogLocalManager.refreshLogs()
                }
            }

            // Fetch server logs
            Rectangle {
                width: 110; height: 28
                radius: 3
                color: serverMouse.containsMouse ? "#1565c0" : "#0d47a1"
                border.color: "#1976d2"; border.width: 1
                opacity: FlightLogManager.loading ? 0.5 : 1.0

                Text {
                    anchors.centerIn: parent
                    text: "Server Logs"
                    font.pixelSize: 11
                    color: "#ffffff"
                }
                MouseArea {
                    id: serverMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !FlightLogManager.loading
                    onClicked: FlightLogManager.fetchServerLogs(root.jwtToken)
                }
            }
        }
    }

    // ── Column headers ────────────────────────────────────────────────────────
    Rectangle {
        id: colHeader
        anchors { top: header.bottom; left: parent.left; right: parent.right }
        height: 28
        color: "#1e1e1e"

        RowLayout {
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            spacing: 0
            Text { text: "#";          font.pixelSize: 10; color: "#8c8c8c"; Layout.preferredWidth: 80  }
            Text { text: "TIMESTAMP";  font.pixelSize: 10; color: "#8c8c8c"; Layout.preferredWidth: 160 }
            Text { text: "EVENT";      font.pixelSize: 10; color: "#8c8c8c"; Layout.preferredWidth: 160 }
            Text { text: "VEHICLE ID"; font.pixelSize: 10; color: "#8c8c8c"; Layout.preferredWidth: 100 }
            Text { text: "DETAILS";    font.pixelSize: 10; color: "#8c8c8c"; Layout.preferredWidth: 120 }
            Text { text: "SOURCE";     font.pixelSize: 10; color: "#8c8c8c"; Layout.fillWidth: true    }
        }
    }

    // ── Log list ──────────────────────────────────────────────────────────────
    ListView {
        id: logList
        anchors { top: colHeader.bottom; left: parent.left; right: parent.right; bottom: footer.top }
        clip: true
        model: root.allLogs

        delegate: Rectangle {
            width:  logList.width
            height: 40
            color:  index % 2 === 0 ? "#222222" : "#2b2b2b"

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width; height: 1
                color: "#1e1e1e"
            }

            RowLayout {
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                spacing: 0

                // ID badge
                Rectangle {
                    Layout.preferredWidth: 80
                    height: 20; radius: 2
                    color: "#1e1e1e"
                    border.color: "#5a5a5a"; border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: modelData["id"] || "-"
                        font.pixelSize: 10
                        color: "#8c8c8c"
                    }
                }

                Text {
                    text: modelData["timestamp"] || "-"
                    font.pixelSize: 12; color: "#ffffff"
                    Layout.preferredWidth: 160
                    elide: Text.ElideRight
                }

                // Event badge
                Rectangle {
                    Layout.preferredWidth: 160
                    height: 20; radius: 2
                    color: _eventColor(modelData["event"] || "")
                    Text {
                        anchors.centerIn: parent
                        text: modelData["event"] || "-"
                        font.pixelSize: 10; font.bold: true
                        color: "#ffffff"
                    }
                }

                Text {
                    text: modelData["vehicleId"] || "N/A"
                    font.pixelSize: 12; color: "#ffffff"
                    Layout.preferredWidth: 100
                    elide: Text.ElideRight
                }

                Text {
                    text: modelData["details"] || "-"
                    font.pixelSize: 12; color: "#8c8c8c"
                    Layout.preferredWidth: 120
                    elide: Text.ElideRight
                }

                // Source badge: LOCAL (grey) or SERVER (blue)
                Rectangle {
                    Layout.fillWidth: true
                    height: 18; radius: 2
                    width: 60
                    color: modelData["source"] === "server" ? "#0d47a1" : "#2a2a2a"
                    border.color: modelData["source"] === "server" ? "#1976d2" : "#444444"
                    border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: modelData["source"] === "server" ? "SERVER" : "LOCAL"
                        font.pixelSize: 9; font.bold: true
                        color: modelData["source"] === "server" ? "#90caf9" : "#8c8c8c"
                    }
                }
            }
        }

        // Empty state
        Text {
            anchors.centerIn: parent
            visible: logList.count === 0
            text: "No flight logs recorded yet.\nPress 'Server Logs' to fetch from server\nor wait for a vehicle to connect."
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 13; color: "#8c8c8c"
            lineHeight: 1.6
        }
    }

    // ── Footer ────────────────────────────────────────────────────────────────
    Rectangle {
        id: footer
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
        height: 28
        color: "#1e1e1e"

        Text {
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            text: "Showing " + logList.count + " entries  •  " +
                  FlightLogLocalManager.recentLogs.length + " local  •  " +
                  FlightLogManager.serverLogs.length + " server"
            font.pixelSize: 10
            color: "#8c8c8c"
        }
    }

    function _eventColor(ev) {
        var e = ev.toUpperCase()
        if (e.indexOf("CONNECT")    >= 0) return "#1565c0"
        if (e.indexOf("DISCONNECT") >= 0) return "#c62828"
        if (e.indexOf("ARM")        >= 0) return "#2e7d32"
        if (e.indexOf("DISARM")     >= 0) return "#e65100"
        if (e.indexOf("TAKEOFF")    >= 0) return "#6a1b9a"
        if (e.indexOf("LAND")       >= 0) return "#00695c"
        if (e.indexOf("ALERT")      >= 0) return "#b71c1c"
        if (e.indexOf("WAYPOINT")   >= 0) return "#00838f"
        if (e.indexOf("RETURN")     >= 0) return "#f9a825"
        if (e.indexOf("SERVER")     >= 0) return "#0d47a1"
        return "#37474f"
    }
}
