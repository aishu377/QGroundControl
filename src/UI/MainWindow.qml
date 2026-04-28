import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import QtQuick.Window

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FactControls
import QGroundControl.FlyView
import QGroundControl.FlightMap
import QGroundControl.PlanView
import QGroundControl.Toolbar
import QGroundControl.Auth 1.0

/// @brief Native QML top level window
/// All properties defined here are visible to all QML pages.
ApplicationWindow {
    id:         mainWindow
    visible:    true
    // The special casing for android prevents white bars from showing up on the edges of the screen with newer android versions
    flags:      Qt.Window | (ScreenTools.isAndroid ? Qt.ExpandedClientAreaHint | Qt.NoTitleBarBackgroundHint : 0)

    Component.onCompleted: {
        if (AuthManager.isLoggedIn) {
            appLoader.sourceComponent = mainAppContent
            firstRunPromptManager.nextPrompt()
        } else {
            appLoader.source = "qrc:/CropXplore/qml/LoginPage.qml"
        }
    }

    /// Saves main window position and size and re-opens it in the same position and size next time
    MainWindowSavedState {
        window: mainWindow
    }

    QtObject {
        id: firstRunPromptManager

        property var currentDialog:     null
        property var rgPromptIds:       QGroundControl.corePlugin.firstRunPromptsToShow()
        property int nextPromptIdIndex: 0

        function clearNextPromptSignal() {
            if (currentDialog) {
                currentDialog.closed.disconnect(nextPrompt)
            }
        }

        function nextPrompt() {
            if (nextPromptIdIndex < rgPromptIds.length) {
                var component = Qt.createComponent(QGroundControl.corePlugin.firstRunPromptResource(rgPromptIds[nextPromptIdIndex]));
                currentDialog = component.createObject(mainWindow)
                currentDialog.closed.connect(nextPrompt)
                currentDialog.open()
                nextPromptIdIndex++
            } else {
                currentDialog = null
                showPreFlightChecklistIfNeeded()
            }
        }
    }

    readonly property real      _topBottomMargins:          ScreenTools.defaultFontPixelHeight * 0.5

    //-------------------------------------------------------------------------
    //-- Global Scope Variables

    QtObject {
        id: globals

        readonly property var       activeVehicle:                  QGroundControl.multiVehicleManager.activeVehicle
        readonly property real      defaultTextHeight:              ScreenTools.defaultFontPixelHeight
        readonly property real      defaultTextWidth:               ScreenTools.defaultFontPixelWidth
        readonly property var       planMasterControllerFlyView:    appLoader.item ? appLoader.item.flyViewItem.planController : null
        readonly property var       guidedControllerFlyView:        appLoader.item ? appLoader.item.flyViewItem.guidedController : null

        property int                validationErrorCount:           0
        property string             navigationBlockedReason:        ""
        property bool               commingFromRIDIndicator:        false
    }

    /// Default color palette used throughout the UI
    QGCPalette { id: qgcPal; colorGroupEnabled: true }

    //-------------------------------------------------------------------------
    //-- Actions

    signal armVehicleRequest
    signal forceArmVehicleRequest
    signal disarmVehicleRequest
    signal vtolTransitionToFwdFlightRequest
    signal vtolTransitionToMRFlightRequest
    signal showPreFlightChecklistIfNeeded

    //-------------------------------------------------------------------------
    //-- Global Scope Functions

    function allowViewSwitch(previousValidationErrorCount = 0, showErrorOnDisallow = true) {
        if (globals.navigationBlockedReason !== "") {
            if (showErrorOnDisallow) {
                validationErrorToast.text = globals.navigationBlockedReason
                if (validationErrorToast.visible) { validationErrorToast.close() }
                validationErrorToast.open()
            }
            return false
        }
        if (mainWindow.activeFocusControl instanceof FactTextField) {
            mainWindow.activeFocusControl._onEditingFinished()
        }
        var allowed = globals.validationErrorCount <= previousValidationErrorCount
        if (!allowed && showErrorOnDisallow) {
            validationErrorToast.text = qsTr("Please correct the invalid value before continuing")
            if (validationErrorToast.visible) { validationErrorToast.close() }
            validationErrorToast.open()
        }
        return allowed
    }

    function showPlanView() {
        if (!appLoader.item) return
        appLoader.item.flyViewItem.visible  = false
        appLoader.item.planViewItem.visible = true
        toolDrawer.visible = false
    }

    function showFlyView() {
        if (!appLoader.item) return
        appLoader.item.flyViewItem.visible  = true
        appLoader.item.planViewItem.visible = false
        toolDrawer.visible = false
    }

    function showTool(toolTitle, toolSource, toolIcon) {
        toolDrawer.backIcon     = appLoader.item ? (appLoader.item.flyViewItem.visible ? "/qmlimages/PaperPlane.svg" : "/qmlimages/Plan.svg") : "/qmlimages/PaperPlane.svg"
        toolDrawer.toolTitle    = toolTitle
        toolDrawer.toolSource   = toolSource
        toolDrawer.toolIcon     = toolIcon
        toolDrawer.visible      = true
    }

    function showAnalyzeTool() {
        showTool(qsTr("Analyze Tools"), "qrc:/qml/QGroundControl/AnalyzeView/AnalyzeView.qml", "/qmlimages/Analyze.svg")
    }

    function showVehicleConfig() {
        showTool(qsTr("Vehicle Configuration"), "qrc:/qml/QGroundControl/VehicleSetup/VehicleConfigView.qml", "/qmlimages/Gears.svg")
    }

    function showVehicleConfigParametersPage() {
        showVehicleConfig()
        toolDrawerLoader.item.showParametersPanel()
    }

    function showKnownVehicleComponentConfigPage(knownVehicleComponent) {
        showVehicleConfig()
        let vehicleComponent = globals.activeVehicle.autopilotPlugin.findKnownVehicleComponent(knownVehicleComponent)
        if (vehicleComponent) {
            toolDrawerLoader.item.showVehicleComponentPanel(vehicleComponent)
        }
    }

    function showSettingsTool(settingsPage = "") {
        showTool(qsTr("Application Settings"), "qrc:/qml/QGroundControl/Controls/AppSettings.qml", "/res/QGCLogoWhite")
        if (settingsPage !== "") {
            toolDrawerLoader.item.showSettingsPage(settingsPage)
        }
    }

    //-------------------------------------------------------------------------
    //-- Global simple message dialog

    function _showMessageDialogWorker(owner, dialogTitle, dialogText, buttons = Dialog.Ok, acceptFunction = null, closeFunction = null) {
        let dialog = simpleMessageDialogComponent.createObject(owner, { title: dialogTitle, text: dialogText, buttons: buttons, acceptFunction: acceptFunction, closeFunction: closeFunction })
        dialog.open()
    }

    function _showMessageDialog(dialogTitle, dialogText) {
        _showMessageDialogWorker(mainWindow, dialogTitle, dialogText)
    }

    Connections {
        target: QGroundControl
        function onShowMessageDialogRequested(owner, title, text, buttons, acceptFunction, closeFunction) {
            _showMessageDialogWorker(owner, title, text, buttons, acceptFunction, closeFunction)
        }
    }

    Component {
        id: simpleMessageDialogComponent
        QGCSimpleMessageDialog {
        }
    }

    property bool _forceClose: false

    function finishCloseProcess() {
        _forceClose = true
        firstRunPromptManager.clearNextPromptSignal()
        QGroundControl.linkManager.shutdown()
        QGroundControl.videoManager.stopVideo()
        mainWindow.close()
    }

    readonly property int _skipUnsavedMissionCheckMask:         0x01
    readonly property int _skipPendingParameterWritesCheckMask: 0x02
    readonly property int _skipActiveConnectionsCheckMask:      0x04
    property int _closeChecksToSkip: 0

    function performCloseChecks() {
        if (!(_closeChecksToSkip & _skipUnsavedMissionCheckMask) && !checkForUnsavedMission())             { return false }
        if (!(_closeChecksToSkip & _skipPendingParameterWritesCheckMask) && !checkForPendingParameterWrites()) { return false }
        if (!(_closeChecksToSkip & _skipActiveConnectionsCheckMask) && !checkForActiveConnections())       { return false }
        finishCloseProcess()
        return true
    }

    property string closeDialogTitle: qsTr("Close %1").arg(QGroundControl.appName)

    function checkForUnsavedMission() {
        if (appLoader.item && (appLoader.item.planViewItem._planMasterController.dirtyForSave || appLoader.item.planViewItem._planMasterController.dirtyForUpload)) {
            QGroundControl.showMessageDialog(mainWindow, closeDialogTitle,
                qsTr("You have a mission edit in progress which has not been saved/uploaded. If you close you will lose changes. Are you sure you want to close?"),
                Dialog.Yes | Dialog.No,
                function() { _closeChecksToSkip |= _skipUnsavedMissionCheckMask; performCloseChecks() })
            return false
        }
        return true
    }

    function checkForPendingParameterWrites() {
        for (var index=0; index<QGroundControl.multiVehicleManager.vehicles.count; index++) {
            if (QGroundControl.multiVehicleManager.vehicles.get(index).parameterManager.pendingWrites) {
                QGroundControl.showMessageDialog(mainWindow, closeDialogTitle,
                    qsTr("You have pending parameter updates to a vehicle. If you close you will lose changes. Are you sure you want to close?"),
                    Dialog.Yes | Dialog.No,
                    function() { _closeChecksToSkip |= _skipPendingParameterWritesCheckMask; performCloseChecks() })
                return false
            }
        }
        return true
    }

    function checkForActiveConnections() {
        if (QGroundControl.multiVehicleManager.activeVehicle) {
            QGroundControl.showMessageDialog(mainWindow, closeDialogTitle,
                qsTr("There are still active connections to vehicles. Are you sure you want to exit?"),
                Dialog.Yes | Dialog.No,
                function() { _closeChecksToSkip |= _skipActiveConnectionsCheckMask; performCloseChecks() })
            return false
        }
        return true
    }

    onClosing: (close) => {
        if (!_forceClose) {
            _closeChecksToSkip = 0
            close.accepted = performCloseChecks()
        }
    }

    background: Rectangle {
        anchors.fill: parent
        color:        QGroundControl.globalPalette.window
    }

    Loader {
        id:           appLoader
        anchors.fill: parent
    }

    Connections {
        target: AuthManager
        function onLoginStatusChanged() {
            if (AuthManager.isLoggedIn) {
                appLoader.source = ""
                appLoader.sourceComponent = mainAppContent
                firstRunPromptManager.nextPrompt()
            } else {
                appLoader.sourceComponent = null
                appLoader.source = "qrc:/CropXplore/qml/LoginPage.qml"
            }
        }
    }

    Component {
        id: mainAppContent
        Item {
            anchors.fill: parent
            property alias flyViewItem:  flyView
            property alias planViewItem: planView

            FlyView  { id: flyView;  anchors.fill: parent }
            PlanView { id: planView; anchors.fill: parent; visible: false }
        }
    }

    footer: LogReplayStatusBar {
        visible: QGroundControl.settingsManager.flyViewSettings.showLogReplayStatusBar.rawValue
    }

    MessageDialog {
        id: showTouchAreasNotification
        title:   qsTr("Debug Touch Areas")
        text:    qsTr("Touch Area display toggled")
        buttons: MessageDialog.Ok
    }

    MessageDialog {
        id:      advancedModeOnConfirmation
        title:   qsTr("Advanced Mode")
        text:    QGroundControl.corePlugin.showAdvancedUIMessage
        buttons: MessageDialog.Yes | MessageDialog.No
        onButtonClicked: function (button, role) {
            if (button === MessageDialog.Yes) { QGroundControl.corePlugin.showAdvancedUI = true }
        }
    }

    MessageDialog {
        id:      advancedModeOffConfirmation
        title:   qsTr("Advanced Mode")
        text:    qsTr("Turn off Advanced Mode?")
        buttons: MessageDialog.Yes | MessageDialog.No
        onButtonClicked: function (button, role) {
            if (button === MessageDialog.Yes) { QGroundControl.corePlugin.showAdvancedUI = false }
        }
    }

    function showToolSelectDialog() {
        if (mainWindow.allowViewSwitch()) {
            mainWindow.showIndicatorDrawer(toolSelectComponent, null)
        }
    }

    ToolTip {
        id:          validationErrorToast
        x:           (mainWindow.width - width) / 2
        y:           mainWindow.height - height - ScreenTools.defaultFontPixelHeight * 3
        timeout:     3000
        closePolicy: Popup.NoAutoClose
        text:        qsTr("Please correct the invalid value before continuing")

        background: Rectangle {
            color:  qgcPal.alertBackground
            radius: ScreenTools.defaultFontPixelWidth / 2
        }
        contentItem: QGCLabel {
            text:  validationErrorToast.text
            color: qgcPal.alertText
        }
    }

    Component {
        id: toolSelectComponent
        SelectViewDropdown {}
    }

    Rectangle {
        id:      toolDrawer
        anchors.fill: parent
        visible: false
        color:   qgcPal.window

        property var    backIcon
        property string toolTitle
        property alias  toolSource: toolDrawerLoader.source
        property var    toolIcon

        onVisibleChanged: {
            if (!toolDrawer.visible) { toolDrawerLoader.source = "" }
        }

        DeadMouseArea { anchors.fill: parent }

        Rectangle {
            id:             toolDrawerToolbar
            anchors.left:   parent.left
            anchors.right:  parent.right
            anchors.top:    parent.top
            height:         ScreenTools.toolbarHeight
            color:          qgcPal.toolbarBackground

            RowLayout {
                anchors.leftMargin: ScreenTools.defaultFontPixelWidth
                anchors.left:       parent.left
                anchors.top:        parent.top
                anchors.bottom:     parent.bottom
                spacing:            ScreenTools.defaultFontPixelWidth

                QGCToolBarButton {
                    height:      parent.height
                    icon.source: "/res/QGCLogoFull.svg"
                    logo:        true
                    onClicked:   mainWindow.showToolSelectDialog()
                }
                QGCLabel {
                    text:           toolDrawer.toolTitle
                    font.pointSize: ScreenTools.largeFontPointSize
                }
            }
        }

        Loader {
            id:             toolDrawerLoader
            anchors.left:   parent.left
            anchors.right:  parent.right
            anchors.top:    toolDrawerToolbar.bottom
            anchors.bottom: parent.bottom

            Connections {
                target:              toolDrawerLoader.item
                ignoreUnknownSignals: true
                function onPopout() { toolDrawer.visible = false }
            }
        }
    }

    //-------------------------------------------------------------------------
    //-- Critical Vehicle Message Popup

    function showCriticalVehicleMessage(message) {
        closeIndicatorDrawer()
        if (criticalVehicleMessagePopup.visible || QGroundControl.videoManager.fullScreen) {
            criticalVehicleMessagePopup.additionalCriticalMessagesReceived = true
        } else {
            criticalVehicleMessagePopup.criticalVehicleMessage = message
            criticalVehicleMessagePopup.additionalCriticalMessagesReceived = false
            criticalVehicleMessagePopup.open()
        }
    }

    Popup {
        id:     criticalVehicleMessagePopup
        y:      ScreenTools.toolbarHeight + ScreenTools.defaultFontPixelHeight
        x:      Math.round((mainWindow.width - width) * 0.5)
        width:  mainWindow.width * 0.55
        height: criticalVehicleMessageText.contentHeight + ScreenTools.defaultFontPixelHeight * 2
        modal:  false
        focus:  true

        property alias criticalVehicleMessage:             criticalVehicleMessageText.text
        property bool  additionalCriticalMessagesReceived: false

        background: Rectangle {
            anchors.fill: parent
            color:        qgcPal.alertBackground
            radius:       ScreenTools.defaultFontPixelHeight * 0.5
            border.color: qgcPal.alertBorder
            border.width: 2

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top:              parent.top
                anchors.topMargin:        -(height / 2)
                color:        qgcPal.alertBackground
                radius:       ScreenTools.defaultFontPixelHeight * 0.25
                border.color: qgcPal.alertBorder
                border.width: 1
                width:  vehicleWarningLabel.contentWidth  + _margins
                height: vehicleWarningLabel.contentHeight + _margins
                property real _margins: ScreenTools.defaultFontPixelHeight * 0.25
                QGCLabel {
                    id:              vehicleWarningLabel
                    anchors.centerIn: parent
                    text:            qsTr("Vehicle Error")
                    font.pointSize:  ScreenTools.smallFontPointSize
                    color:           qgcPal.alertText
                }
            }

            Rectangle {
                id:                       additionalErrorsIndicator
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom:           parent.bottom
                anchors.bottomMargin:     -(height / 2)
                color:        qgcPal.alertBackground
                radius:       ScreenTools.defaultFontPixelHeight * 0.25
                border.color: qgcPal.alertBorder
                border.width: 1
                width:   additionalErrorsLabel.contentWidth  + _margins
                height:  additionalErrorsLabel.contentHeight + _margins
                visible: criticalVehicleMessagePopup.additionalCriticalMessagesReceived
                property real _margins: ScreenTools.defaultFontPixelHeight * 0.25
                QGCLabel {
                    id:              additionalErrorsLabel
                    anchors.centerIn: parent
                    text:            qsTr("Additional errors received")
                    font.pointSize:  ScreenTools.smallFontPointSize
                    color:           qgcPal.alertText
                }
            }
        }

        QGCLabel {
            id:              criticalVehicleMessageText
            width:           criticalVehicleMessagePopup.width - ScreenTools.defaultFontPixelHeight
            anchors.centerIn: parent
            wrapMode:        Text.WordWrap
            color:           qgcPal.alertText
            textFormat:      TextEdit.RichText
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {
                criticalVehicleMessagePopup.close()
                if (criticalVehicleMessagePopup.additionalCriticalMessagesReceived) {
                    criticalVehicleMessagePopup.additionalCriticalMessagesReceived = false
                    flyView.dropMainStatusIndicatorTool()
                } else {
                    QGroundControl.multiVehicleManager.activeVehicle.resetErrorLevelMessages()
                }
            }
        }
    }

    //-------------------------------------------------------------------------
    //-- Indicator Drawer

    function showIndicatorDrawer(drawerComponent, indicatorItem) {
        indicatorDrawer.sourceComponent = drawerComponent
        indicatorDrawer.indicatorItem   = indicatorItem
        indicatorDrawer.open()
    }

    function closeIndicatorDrawer() {
        indicatorDrawer.close()
    }

    Popup {
        id:          indicatorDrawer
        x:           calcXPosition()
        y:           ScreenTools.toolbarHeight + _margins
        leftInset:   0; rightInset: 0; topInset: 0; bottomInset: 0
        padding:     _margins * 2
        visible:     false
        modal:       true
        focus:       true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        property var  sourceComponent
        property var  indicatorItem
        property bool _expanded: false
        property real _margins:  ScreenTools.defaultFontPixelHeight / 4

        function calcXPosition() {
            if (indicatorItem) {
                var xCenter = indicatorItem.mapToItem(mainWindow.contentItem, indicatorItem.width / 2, 0).x
                return Math.max(_margins, Math.min(xCenter - (contentItem.implicitWidth / 2),
                    mainWindow.contentItem.width - contentItem.implicitWidth - _margins - (indicatorDrawer.padding * 2) - (ScreenTools.defaultFontPixelHeight / 2)))
            }
            return _margins
        }

        onOpened: { _expanded = false; indicatorDrawerLoader.sourceComponent = indicatorDrawer.sourceComponent }
        onClosed:  { _expanded = false; indicatorItem = undefined; indicatorDrawerLoader.sourceComponent = undefined }

        background: Item {
            Rectangle {
                id:           backgroundRect
                anchors.fill: parent
                color:        QGroundControl.globalPalette.window
                radius:       indicatorDrawer._margins
                opacity:      0.85
            }
            Rectangle {
                anchors.horizontalCenter: backgroundRect.right
                anchors.verticalCenter:   backgroundRect.top
                width:  ScreenTools.largeFontPixelHeight; height: width; radius: width / 2
                color:        QGroundControl.globalPalette.button
                border.color: QGroundControl.globalPalette.buttonText
                visible: indicatorDrawerLoader.item && indicatorDrawerLoader.item._showExpand && !indicatorDrawer._expanded
                QGCLabel    { anchors.centerIn: parent; text: ">"; color: QGroundControl.globalPalette.buttonText }
                QGCMouseArea { fillItem: parent; onClicked: indicatorDrawer._expanded = true }
            }
        }

        contentItem: QGCFlickable {
            implicitWidth:  Math.min(mainWindow.contentItem.width  - (2 * indicatorDrawer._margins) - (indicatorDrawer.padding * 2), indicatorDrawerLoader.width)
            implicitHeight: Math.min(mainWindow.contentItem.height - ScreenTools.toolbarHeight - (2 * indicatorDrawer._margins) - (indicatorDrawer.padding * 2), indicatorDrawerLoader.height)
            contentWidth:  indicatorDrawerLoader.width
            contentHeight: indicatorDrawerLoader.height

            Loader {
                id: indicatorDrawerLoader
                Binding { target: indicatorDrawerLoader.item; property: "expanded"; value: indicatorDrawer._expanded }
                Binding { target: indicatorDrawerLoader.item; property: "drawer";   value: indicatorDrawer }
            }
        }
    }

    function createWindowedAnalyzePage(title, source, requiresVehicle) {
        var windowedPage = windowedAnalyzePage.createObject(mainWindow)
        windowedPage.title           = title
        windowedPage.source          = source
        windowedPage.requiresVehicle = requiresVehicle
    }

    Component {
        id: windowedAnalyzePage
        Window {
            width:   ScreenTools.defaultFontPixelWidth  * 100
            height:  ScreenTools.defaultFontPixelHeight * 40
            visible: true

            property alias source:          loader.source
            property bool  requiresVehicle: false

            Connections {
                target: QGroundControl.multiVehicleManager
                function onActiveVehicleChanged() { if (requiresVehicle) close() }
            }

            Rectangle {
                color:        QGroundControl.globalPalette.window
                anchors.fill: parent
                Loader { id: loader; anchors.fill: parent; onLoaded: item.popped = true }
            }

            onClosing: { visible = false; source = ""; Qt.callLater(destroy) }
        }
    }

    // ── CropXplore Launch Spinner ─────────────────────────────────────────────
    //
    // The success toast is shown INSIDE OtpPage's verify button (uiState="success").
    // After 1.5s OtpPage calls launchQGC() → onLoginStatusChanged fires here
    // → spinner shows for 2s over the loading QGC FlyView.
    //
    Connections {
        target: AuthManager
        function onLoginStatusChanged() {
            if (AuthManager.isLoggedIn) {
                launchSpinner.visible = true
                spinnerHideTimer.start()
            }
        }
    }

    Timer {
        id:       spinnerHideTimer
        interval: 2000
        repeat:   false
        onTriggered: launchSpinner.visible = false
    }

    Rectangle {
        id:           launchSpinner
        anchors.fill: parent
        color:        "#0a0f0d"
        visible:      false
        z:            9999

        onVisibleChanged: {
            if (visible) {
                spinnerBgRing.requestPaint()
                spinnerArc.requestPaint()
            }
        }

        Item {
            anchors.centerIn: parent
            width:  220
            height: 220

            Canvas {
                id:           spinnerBgRing
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.beginPath()
                    ctx.arc(width / 2, height / 2, 90, 0, Math.PI * 2)
                    ctx.strokeStyle = "#1f3328"
                    ctx.lineWidth   = 14
                    ctx.stroke()
                }
            }

            Item {
                anchors.fill: parent
                RotationAnimation on rotation {
                    from: 0; to: 360; duration: 1200
                    loops:   Animation.Infinite
                    running: launchSpinner.visible
                }
                Canvas {
                    id:           spinnerArc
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
    // ── End CropXplore Launch Spinner ─────────────────────────────────────────
}
