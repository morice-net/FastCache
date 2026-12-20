// qmllint disable unqualified
// qmllint disable missing-property

import QtQuick

FastPopup {
    id: ownerProfile
    closeButtonVisible: false

    property string originalUrl
    property string authCode: ""
    property bool hasLeftApp: false

    onOpened: {
        hasLeftApp = false
        if (originalUrl !== "") {
            Qt.openUrlExternally(originalUrl)
        }
    }

    Connections {
        target: Qt.application
        ignoreUnknownSignals: true

        function onUrlActivated(url) {
            var urlStr = url.toString()
            if (urlStr.indexOf("?code=") !== -1) {
                ownerProfile.authCode = urlStr.split("?code=")[1].split("&")[0]
                ownerProfile.close()
            }
        }

        function onStateChanged() {
            if (Qt.application["state"] !== Qt.ApplicationActive) {
                ownerProfile.hasLeftApp = true
            }
            else if (ownerProfile.hasLeftApp) {
                closeTimer.start()
            }
        }
    }

    Timer {
        id: closeTimer
        interval: 300
        repeat: false
        onTriggered: {
            if (ownerProfile.visible) {
                ownerProfile.close()
            }
        }
    }
}
