import QtQuick
import QtQuick.Controls as QQ

QQ.ToolTip {
    id: hint
    delay: 600
    timeout: 5000
    padding: 10
    horizontalPadding: 13
    width: Math.min(365, label.implicitWidth+2*horizontalPadding)
    contentItem: Label {
        id: label
        text: hint.text
        font.pixelSize: 13
        color: "#ebebeb"
        wrapMode: Text.WordWrap
    }
    background: Rectangle { radius: 9; color: "#141414"; border.color: "#373737" }
}
