import QtQuick
import QtQuick.Controls as QQ
QQ.AbstractButton {
    id: b
    property string iconName: ""
    property bool brand: false
    property bool plain: false
    property bool active: false
    property string tip: ""
    property int iconSize: 21
    property int size: 15
    property color ink: brand ? "#101010" : "#ebebeb"
    implicitWidth: inner.implicitWidth + (text ? 32 : 16)
    implicitHeight: 40
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: text || tip
    Hint { visible: b.hovered && b.tip!=="" && !b.pressed; text: b.tip }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    opacity: enabled ? 1 : 0.6
    scale: pressed ? 0.96 : hovered && enabled ? 1.035 : 1
    Behavior on scale { NumberAnimation { duration: 155; easing.type: Easing.OutCubic } }
    background: Rectangle {
        radius: 13
        color: b.brand ? (b.hovered?"#ffffff":"#e7e7e7") :
            b.active ? "#323232" : b.hovered ? "#25ffffff" : b.plain ? "transparent" : "#ed202020"
        border.width: b.visualFocus ? 2 : 0
        border.color: b.visualFocus ? "white" : "#36ffffff"
        Behavior on color { ColorAnimation { duration: 130 } }
    }
    contentItem: Item {
        Row {
            id: inner
            anchors.centerIn: parent
            spacing: 8
            Glyph { visible: !!b.iconName; text: b.iconName; font.pixelSize: b.iconSize; color: b.ink; anchors.verticalCenter: parent.verticalCenter }
            Label { visible: !!b.text; text: b.text; font.pixelSize: b.size; font.weight: Font.DemiBold; color:b.ink; anchors.verticalCenter:parent.verticalCenter }
        }
    }
}
