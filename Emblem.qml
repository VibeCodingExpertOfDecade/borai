import QtQuick

Rectangle {
    radius:width*0.215
    color:"black"
    Image {
        anchors.centerIn:parent
        width:parent.width*0.84;height:width
        source:"art/borai.png"
        sourceSize.width:192
        smooth:true;mipmap:true
    }
}
