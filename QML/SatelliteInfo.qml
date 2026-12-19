// qmllint disable unqualified

import QtPositioning
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import FastCache

import "JavaScript/Palette.js" as Palette
import "JavaScript/MainFunctions.js" as Functions

Rectangle {
    id: page
    height: parent.height
    width: parent.width
    x: -parent.width
    y: -parent.height

    Behavior on x { NumberAnimation { duration: 600 } }
    Behavior on y { NumberAnimation { duration: 600 } }

    property color inUseColor: "#7FFF0000"
    property color inViewColor: "#7F0000FF"

    property var posData: locationSource
    onPosDataChanged: {
        if(posData.latitude.toString() !== "NaN")
            positionAndStatus.latitudeString = Functions.formatLat(posData.latitude)
        if(posData.longitude.toString() !== "NaN")
            positionAndStatus.longitudeString = Functions.formatLon(posData.longitude)
        if(currentPosition.position.altitudeValid)
            positionAndStatus.altString = currentPosition.position.coordinate.altitude.toFixed(0) + " m"
        if(currentPosition.position.speedValid)  {
            positionAndStatus.speedString = (currentPosition.position.speed  * 3.6 ).toFixed(0)    + " km/h"
            speed = currentPosition.position.speed   // m/s
        }
        if(currentPosition.position.horizontalAccuracyValid)
            positionAndStatus.precisionString = currentPosition.position.horizontalAccuracy.toFixed(0) + " m"
    }

    // The model structure is:
    // { "id": 1, "rssi": 10, "azimuth": 150, "elevation": 25, "inUse": false }
    property var satellitesModel: []
    property var inUseIds: new Set()

    function updateModel() {
        let intermediateModel = []
        intermediateModel.length = satelliteSource.satellitesInView.length
        for (var i = 0; i < satelliteSource.satellitesInView.length; ++i) {
            let sat = satelliteSource.satellitesInView[i]
            intermediateModel[i] = {
                "id": sat.satelliteIdentifier,
                "rssi": sat.signalStrength,
                "azimuth": sat.attribute(GeoSatelliteInfo.Azimuth),
                "elevation": sat.attribute(GeoSatelliteInfo.Elevation),
                "inUse": inUseIds.has(sat.satelliteIdentifier)
            }
        }

        satellitesModel = intermediateModel
    }

    function toggleState() {
        switch (statesItem.state) {
        case "stopped":
            statesItem.state = "running"
            break
        case "running":
            statesItem.state = "stopped"
            break        }
    }

    function updateActive(state) {
        satelliteSource.active = state
    }

    SatelliteSource {
        id: satelliteSource
        updateInterval: 1000
        onSatellitesInViewChanged: page.updateModel()
        onSatellitesInUseChanged: {
            page.inUseIds.clear()
            for (var i = 0; i < satellitesInUse.length; ++i)
                page.inUseIds.add(satellitesInUse[i].satelliteIdentifier)
            page.updateModel()
        }
    }

    // display
    Column {
        spacing: 20
        width: parent.width
        anchors.horizontalCenter: parent.horizontalCenter

        StackLayout {
            id: viewsLayout
            width: parent.width
            height: main.width * 0.7
            anchors.horizontalCenter: parent.horizontalCenter

            SatSkyView {
                satellitesModel: page.satellitesModel
                inViewColor: page.inViewColor
                inUseColor: page.inUseColor
            }

            SatRssiView {
                satellitesModel: page.satellitesModel
                inViewColor: page.inViewColor
                inUseColor: page.inUseColor
            }
        }

        Row {
            id: switchButtons
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            FastButton {
                id: skyView
                text: "Vue du ciel"
                font.pointSize: 15
                onClicked: viewsLayout.currentIndex = 0 // sky view
            }

            FastButton {
                id: rssiView
                text: "Vue RSSI"
                font.pointSize: 15
                onClicked: viewsLayout.currentIndex = 1  // RSSI view
            }
        }

        FastButton {
            id: modeButton
            anchors.horizontalCenter: parent.horizontalCenter
            font.pointSize: 15
            onClicked: page.toggleState()
        }

        SatPositionStatus {
            id: positionAndStatus
            width: parent.width
        }
    }

    Item {
        id: statesItem
        visible: false
        state: "stopped"
        states: [
            State {
                name: "stopped"
                PropertyChanges {
                    target: modeButton
                    text: qsTr("Activer")
                }
                PropertyChanges {
                    target: positionAndStatus
                    statusString: "Animation arrêtée"
                }
                StateChangeScript {
                    script: page.updateActive(false)
                }
            },
            State {
                name: "running"
                PropertyChanges {
                    target: modeButton
                    text: qsTr("Stop")
                }
                PropertyChanges {
                    target: positionAndStatus
                    statusString: "Animation en cours"
                }
                StateChangeScript {
                    script: page.updateActive(true)
                }
            }
        ]
    }

    function statusStringGps() {
        if(statesItem.state === "stopped") {
            return  "Animation arrêtée"
        }  else if(statesItem.state === "running") {
            return "Animation en cours"
        }
    }

    function showMenu() {
        console.log("Show menu...")
        page.x = 0
        page.y = 0
    }

    function hideMenu() {
        console.log("Hide menu...")
        page.x = page.width * -1
        page.y = page.height * -1
    }

    function isMenuVisible() {
        return (page.x >= 0)
    }
}


