import QtQuick
import QtQuick.Dialogs
import QtQuick.Controls as QQ

Item {
    id: panel
    required property var launcher
    readonly property var profiles: launcher.items.filter(it=>it.custom || it.key==="geni:"+launcher.version)
    readonly property var picked: launcher.byKey(launcher.modKey)
    readonly property int current: profiles.findIndex(it=>it.key===launcher.modKey)
    property bool reverse:false
    readonly property int activeCount: launcher.mods.filter(m=>m.enabled!==false).length
    FileDialog {
        id:modPicker
        title:(launcher.english?"Choose a trusted Fabric mod":"Wybierz zaufany mod Fabric")
        nameFilters:[(launcher.english?"Fabric mods (*.jar *.JAR)":"Mody Fabric (*.jar *.JAR)")]
        fileMode:FileDialog.OpenFiles
        onAccepted:launcher.importJars(launcher.modKey,Array.from(selectedFiles,url=>url.toString()))
    }
    function resetSearch() {search.clear()}
    function step(offset) {
        const it=profiles[(current+offset+profiles.length)%profiles.length]
        if(it) { search.clear();launcher.openMods(it.key) }
    }
    Label {text:(launcher.english?"Mods":"Mody");font.pixelSize:34;font.weight:Font.Bold;font.letterSpacing:-1}
    Label {
        y:43;color:"#acacac";font.pixelSize:12
        text:launcher.english?"Drop JAR files anywhere in the window":"Przeciągnij pliki JAR na okno launchera"
    }
    Row {
        anchors.right:parent.right;spacing:9
        Action {
            text:(launcher.english?"Add JAR":"Dodaj JAR");iconName:"add";brand:true;enabled:!launcher.busy;visible:!!panel.picked.geni
            tip:(launcher.english?"Use trusted files only. Mods run code with access to your computer.":"Wybieraj tylko zaufane pliki. Mody uruchamiają kod z dostępem do komputera.")
            onClicked:modPicker.open()
        }
        Action {text:(launcher.english?"Mods folder":"Folder modów");iconName:"folder_open";enabled:!!launcher.modFolder;onClicked:Qt.openUrlExternally(launcher.modFolder+"/mods")}
        Action {iconName:"refresh";tip:(launcher.english?"Refresh list":"Odśwież listę");enabled:!launcher.busy;onClicked:launcher.openMods(launcher.modKey)}
    }
    Rectangle {
        id:bar;y:64;width:parent.width;height:76;radius:16;color:"#181818"
        Row {
            x:10;anchors.verticalCenter:parent.verticalCenter;spacing:7
            Action {plain:true;iconName:"chevron_left";tip:(launcher.english?"Previous profile":"Poprzedni profil");enabled:!launcher.busy&&panel.profiles.length>1;onClicked:panel.step(-1)}
            Item {
                width:Math.min(300,bar.width*0.32);height:42
                Label {text:panel.picked.title+"  "+(launcher.modKey.split(":")[1]||"");width:parent.width;font.weight:Font.DemiBold;font.pixelSize:16}
                Label {y:24;text:launcher.task==="mods"?(launcher.english?"Loading…":"Wczytuję…"):panel.activeCount+(launcher.english?" active   ·   ":" aktywnych   ·   ")+launcher.mods.length+(launcher.english?" in profile":" w profilu");font.pixelSize:12;color:"#b8b8b8"}
            }
            Action {plain:true;iconName:"chevron_right";tip:(launcher.english?"Next profile":"Następny profil");enabled:!launcher.busy&&panel.profiles.length>1;onClicked:panel.step(1)}
        }
        Action {
            id:order;anchors.right:parent.right;anchors.rightMargin:15;anchors.verticalCenter:parent.verticalCenter
            text:panel.reverse?"Z–A":"A–Z";size:13;iconName:"sort_by_alpha";onClicked:panel.reverse=!panel.reverse
        }
        SearchBox {
            id:search;english:launcher.english;width:parent.width*0.33;anchors.right:order.left;anchors.rightMargin:10;anchors.verticalCenter:parent.verticalCenter
            placeholderText:(launcher.english?"Search mods":"Szukaj modów")
        }
    }
    GridView {
        id:grid
        y:158;width:parent.width;height:parent.height-y;clip:true
        cellWidth:Math.floor((width-4)/(width>=1150?3:2));cellHeight:92
        boundsBehavior:Flickable.StopAtBounds
        readonly property string query:search.text.trim().toLowerCase()
        model:{
            const filtered=launcher.mods.filter(m=>[m.name,m.version,m.file].join(" ").toLowerCase().includes(query))
            return panel.reverse?filtered.reverse():filtered
        }
        onModelChanged:positionViewAtBeginning()
        QQ.ScrollBar.vertical:QQ.ScrollBar {}
        populate:Transition {NumberAnimation{property:"opacity";from:0;to:1;duration:220}}
        delegate:Rectangle {
            id:mod
            required property var modelData
            width:grid.cellWidth-12;height:80;radius:15
            color:hover.hovered?"#292929":"#191919"
            readonly property bool on: modelData.enabled!==false
            opacity:on?1:0.7
            Behavior on opacity {NumberAnimation{duration:160}}
            Behavior on color {ColorAnimation{duration:140}}
            HoverHandler {id:hover}
            Hint {visible:hover.hovered;delay:550;text:mod.modelData.description||mod.modelData.file}
            Rectangle {
                x:14;y:14;width:52;height:52;radius:12;color:"#242424"
                MonoCanvas {
                    id:logo;anchors.centerIn:parent;width:40;height:40;source:mod.modelData.icon||""
                    onPaint:{
                        const c=getContext("2d")
                        c.reset()
                        if(!texture)return
                        const scale=Math.min(width/texture.width,height/texture.height)
                        const w=texture.width*scale,h=texture.height*scale
                        c.drawImage(texture,(width-w)/2,(height-h)/2,w,h)
                    }
                }
                Glyph {visible:!logo.texture;anchors.centerIn:parent;text:"extension";color:"#b4b4b4"}
            }
            Label {x:80;y:16;width:parent.width-x-(panel.picked.geni?80:18);text:mod.modelData.name==="ViaFabric"?"ViaFabric + ViaVersion":mod.modelData.name;font.pixelSize:16;font.weight:Font.DemiBold}
            Label {x:80;y:43;width:parent.width-x-(panel.picked.geni?80:18);text:mod.modelData.version||mod.modelData.file;color:"#b8b8b8";font.pixelSize:13}
            QQ.AbstractButton {
                id:toggle
                anchors.right:parent.right;anchors.rightMargin:12;anchors.verticalCenter:parent.verticalCenter
                visible:!!panel.picked.geni
                width:48;height:42;hoverEnabled:true
                Accessible.name:(mod.on?(launcher.english?"Disable ":"Wyłącz "):(launcher.english?"Enable ":"Włącz "))+mod.modelData.name
                enabled:!launcher.busy&&!mod.modelData.locked
                onClicked:launcher.call("mod-toggle",[launcher.modKey,mod.modelData.file])
                HoverHandler {cursorShape:Qt.PointingHandCursor}
                background:null
                contentItem:Item {
                    Glyph {visible:!!mod.modelData.locked;anchors.centerIn:parent;text:"lock";font.pixelSize:17;color:"#999999"}
                    Rectangle {
                        visible:!mod.modelData.locked;anchors.centerIn:parent;width:40;height:23;radius:12
                        color:mod.on?"#acacac":"#626262";border.color:toggle.visualFocus?"#fff":"transparent"
                        Behavior on color {ColorAnimation{duration:180}}
                        Rectangle {
                            width:17;height:17;radius:9;y:3;x:mod.on?20:3;color:mod.on?"#1e1e1e":"#fff"
                            Behavior on x {NumberAnimation{duration:180;easing.type:Easing.OutCubic}}
                        }
                    }
                }
            }
        }
        Label {anchors.centerIn:parent;visible:!grid.count;color:"#c3c3c3";text:launcher.task==="mods"?(launcher.english?"Loading mods…":"Wczytuję mody…"):grid.query?(launcher.english?"No matching mods":"Brak pasujących modów"):(launcher.english?"No mods in this profile yet":"Ten profil nie ma jeszcze modów")}
    }
}
