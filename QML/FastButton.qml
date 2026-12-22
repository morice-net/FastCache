// qmllint disable unqualified

import QtQuick
import QtQuick.Controls

import "JavaScript/Palette.js" as Palette

Button {
    id:button
    contentItem: Text {
        text: button.text
        font.family: localFont.name
        font.pointSize: button.font.pointSize > 0 ? button.font.pointSize : 12
        color: Palette.greenSea()
        opacity: button.opacity
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
        border.width: button.activeFocus ? 3 : 1
        border.color: Palette.silver()
        color: Palette.white()
        radius: 6
    }
}
