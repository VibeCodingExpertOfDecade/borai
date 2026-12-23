import QtQuick
import QtQuick.Controls as QQ

Item {
    id:nav
    required property var launcher
    readonly property real unit: Math.min(width/114,height/576)
    readonly property bool english: launcher.english
    Canvas {
        anchors.fill:parent
        property real rounding: launcher.corner
        onRoundingChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint:{
            const c=getContext("2d")
            c.reset()
            c.beginPath()
            c.roundedRect(0,0,width+rounding,height,rounding,rounding)
            c.clip()
            c.fillStyle="#0e0e0e"
            c.fillRect(0,0,width,height)
            function haze(x,y,r,color) {
                const g=c.createRadialGradient(x,y,0,x,y,r)
                g.addColorStop(0,color)
                g.addColorStop(1,"rgba(0,0,0,0)")
                c.fillStyle=g
                c.fillRect(0,0,width,height)
            }
            haze(width,0.07*height,width*1.25,"#242424")
            haze(width*0.12,0.59*height,width*1.35,"#1b1b1b")
            haze(width,0.75*height,width*1.3,"#202020")
            haze(0,height,width*1.04,"#242424")
        }
    }
    MouseArea {anchors.fill:parent;onPressed:launcher.startSystemMove()}
    Emblem {
        id:emblem
        anchors.horizontalCenter:parent.horizontalCenter
        y:15*nav.unit;width:84*nav.unit;height:width
        scale:logoHover.hovered?1.08:1
        Behavior on scale {NumberAnimation {duration:380;easing.type:Easing.OutBack}}
        HoverHandler {id:logoHover}
    }
    Rectangle {
        id:marker
        // Keep the marker in logical row units, so resizing cannot make it drift.
        property real row:Math.max(0,[0,3,1,4,2].indexOf(launcher.page))
        anchors.horizontalCenter:parent.horizontalCenter
        width:46*nav.unit;height:width;radius:16*nav.unit;color:"#f1f1f1"
        y:pages.y+(3+row*57)*nav.unit
        Behavior on row {
            enabled:nav.visible && launcher.animate
            NumberAnimation {duration:285;easing.type:Easing.InOutCubic}
        }
    }
    component Tool: QQ.AbstractButton {
        id:tool
        property string symbol
        readonly property bool lit:parent===pages && Math.abs(y-57*marker.row*nav.unit)<22*nav.unit
        width:nav.width;height:52*nav.unit
        hoverEnabled:true;focusPolicy:Qt.StrongFocus
        Accessible.name:text
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        Hint {visible:tool.hovered;text:tool.text}
        background:Item {
            Rectangle {
                anchors.centerIn:parent;width:46*nav.unit;height:width;radius:16*nav.unit
                color:tool.lit?"transparent":tool.pressed?"#4dffffff":tool.hovered||tool.visualFocus?"#20ffffff":"transparent"
                border.color:tool.visualFocus?"white":"transparent"
                Behavior on color {ColorAnimation {duration:170}}
                Behavior on border.color {ColorAnimation {duration:180}}
            }
        }
        contentItem:Glyph {
            text:tool.symbol;font.pixelSize:Math.round(24*nav.unit)
            font.variableAxes:({"FILL":1,"wght":500})
            color:tool.lit?"#161616":tool.hovered?"white":"#b9b9b9"
            scale:tool.pressed?0.86:tool.hovered?1.16:1
            rotation:tool.hovered&&tool.symbol==="settings"?55:0
            Behavior on rotation {NumberAnimation {duration:440;easing.type:Easing.OutCubic}}
            Behavior on scale {NumberAnimation {duration:230;easing.type:Easing.OutBack}}
            Behavior on color {ColorAnimation {duration:65}}
        }
    }
    Column {
        id:pages
        y:133*nav.unit;spacing:5*nav.unit
        Tool {symbol:"home";text:nav.english?"Home":"Start";onClicked:launcher.navigate(0)}
        Tool {symbol:"settings";text:nav.english?"Settings":"Ustawienia";onClicked:launcher.navigate(3)}
        Tool {symbol:"person";text:nav.english?"Account":"Konto";onClicked:launcher.navigate(1)}
        Tool {symbol:"extension";text:nav.english?"Mods":"Mody";onClicked:launcher.navigate(4)}
        Tool {symbol:"terminal";text:nav.english?"Live logs (Ctrl+L)":"Logi na żywo (Ctrl+L)";onClicked:launcher.navigate(2)}
    }
    Tool {
        y:parent.height-115*nav.unit
        symbol:launcher.sound?"volume_up":"volume_off"
        text:launcher.sound?(nav.english?"Mute menu sounds":"Wycisz dźwięki menu"):(nav.english?"Enable menu sounds":"Włącz dźwięki menu")
        onClicked:{launcher.sound=!launcher.sound;launcher.tap()}
    }
    Tool {
        id:language
        y:parent.height-69*nav.unit;symbol:""
        text:nav.english?"Zmień język menu na polski":"Switch menu to English"
        onClicked:{launcher.english=!launcher.english;launcher.tap()}
        Label {
            anchors.centerIn:parent
            text:nav.english?"EN":"PL"
            font.pixelSize:14*nav.unit;font.letterSpacing:1.2;font.weight:Font.Bold
        }
    }
}
