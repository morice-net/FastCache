// qmllint disable unqualified

import QtQuick
import QtQuick.Controls

import "JavaScript/Palette.js" as Palette

FastPopup {
    id: addText

    property list<string> textList: ["Date" , "Heure" , "Utilisateur" , "Propriétaire" , "Nom de la cache" , "Difficulté" , "Terrain" , "Taille"]

    width: item.width + 20
    height: item.height + 20
    backgroundRadius: 8
    backgroundColor: Palette.backgroundGrey()

    Column {
        id: item
        spacing: 5

        Repeater {
            model: textList.length

            Label {
                font.pointSize: 16
                font.family: localFont.name
                text: textList[index]
                color: Palette.greenSea()

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        var now = new Date()
                        var clickedList = [
                                    now.toLocaleDateString(Qt.locale(), Locale.ShortFormat),
                                    now.getHours() + " h : " + now.getMinutes(),
                                    userInfo.name,
                                    fullCache.owner,
                                    fullCache.name,
                                    fullCache.difficulty,
                                    fullCache.terrain,
                                    fullCache.size
                                ]
                        addLog = clickedList[index]
                        addText.close()
                    }
                }
            }
        }
    }
}
