import QtQuick
import QtQuick.Controls as QQ

QQ.TextField {
    id: field
    required property bool english
    height:42;selectByMouse:true;leftPadding:42;rightPadding:36
    font.family:"Poppins";font.pixelSize:14
    color:"#f4f4f4";placeholderTextColor:"#a7a7a7"
    background:Rectangle {
        color:field.activeFocus?"#303030":"#252525";radius:12
        border.color:field.activeFocus?"#9f9f9f":"transparent"
        Behavior on border.color {ColorAnimation{duration:165}}
        Glyph {x:13;anchors.verticalCenter:parent.verticalCenter;text:"search";color:"#b4b4b4";font.pixelSize:21}
    }
    Action {anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter;visible:!!field.text;plain:true;iconName:"close";iconSize:17;tip:field.english?"Clear":"Wyczyść";onClicked:field.clear()}
}
