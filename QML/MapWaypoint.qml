// qmllint disable unqualified

import QtQuick
import QtLocation
import QtPositioning

import "JavaScript/Palette.js" as Palette

MapQuickItem {

    required property int index

    coordinate: QtPositioning.coordinate(fullCache.wptsLat[index], fullCache.wptsLon[index])
    anchorPoint.x: image.width/2
    anchorPoint.y: image.height
    sourceItem: Image {
        id: image
        source: fullCache.wptsIcon[index] !== undefined ? fullCache.wptsIcon[index] : ""
        scale: 1.5

        MouseArea {
            anchors.fill: parent
            onClicked: {
                if(fastMap.compassMapButton) {
                    fastMap.mapItem.deleteCircleWaypoint()
                    fastMap.mapItem.createCircleWaypoint(fullCache.wptsLat[index], fullCache.wptsLon[index])
                    fastCache.compassPageInit(fullCache.wptsDescription[index] , fullCache.wptsLat[index] , fullCache.wptsLon[index])
                }
            }
        }

        Image {
            visible: fullCache.type === "labCache" && fullCache.wptsIsComplete[index]  // if lab cache with stage completed
            anchors.fill: parent
            source: "../Image/" + "icon_check.png"
            scale: 0.7
        }

        Item {
            visible: fullCache.type === "labCache" && fullCache.adventureType === "sequential" && !fullCache.wptsIsComplete[index]
            anchors.fill: parent

            Text {
                anchors.centerIn: parent
                text: index + 1
                color: Palette.black()
                font.bold: true
                font.pixelSize: parent.height * 0.5
            }
        }
    }
}
