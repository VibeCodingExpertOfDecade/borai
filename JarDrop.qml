import QtQuick

DropArea {
    id:area
    required property string profileKey
    required property string profileName
    required property bool english
    property string destination:""
    signal filesDropped(string key,var files)
    signal rejectedFiles()

    onEntered:drag=>{
        if (!drag.hasUrls || !(drag.supportedActions & Qt.CopyAction)) {
            drag.accepted=false
            return
        }
        destination=profileKey
        drag.accept(Qt.CopyAction)
    }
    onPositionChanged:drag=>drag.accept(Qt.CopyAction)
    onExited:destination=""
    onDropped:drop=>{
        const target=destination
        destination=""
        drop.accepted=false
        if (!enabled || !target || target!==profileKey || !(drop.supportedActions & Qt.CopyAction)) return
        const files=Array.from(drop.urls,url=>url.toString())
        if (!files.length || !files.every(uri=>/^file:\/\/(?:localhost)?\/.*\.jar$/i.test(uri))) {
            rejectedFiles()
            return
        }
        // Always copy, even if the file manager initially proposed moving the files.
        drop.accept(Qt.CopyAction)
        filesDropped(target,files)
    }
    Rectangle {
        anchors.fill:parent;anchors.margins:12;radius:22
        color:"#ee090909";border.color:"#a0ffffff";border.width:2
        opacity:area.containsDrag&&area.enabled&&area.destination===area.profileKey?1:0
        visible:opacity>0
        Behavior on opacity {NumberAnimation {duration:105}}
        Column {
            width:parent.width-64;anchors.centerIn:parent;spacing:9
            Glyph {text:"file_download";font.pixelSize:52;anchors.horizontalCenter:parent.horizontalCenter}
            Label {
                anchors.horizontalCenter:parent.horizontalCenter
                text:area.english?"Drop Fabric mods here":"Upuść tutaj mody Fabric"
                font.weight:Font.Bold;font.pixelSize:26
            }
            Label {
                width:parent.width;horizontalAlignment:Text.AlignHCenter
                text:area.profileName+"  ·  Minecraft "+area.profileKey.split(":")[1]
                font.pixelSize:18;color:"#dfdfdf"
            }
            Label {
                anchors.horizontalCenter:parent.horizontalCenter
                text:area.english?"Only add JARs you trust":"Dodawaj tylko zaufane pliki JAR"
                font.pixelSize:13;color:"#adadad"
            }
        }
    }
}
