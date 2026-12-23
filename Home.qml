import QtQuick
import QtQuick.Controls as QQ

Item {
    id:home
    required property var launcher
    property alias lake:hero.lake
    property alias play:play
    property alias versionButton:versionButton
    property alias profileButton:profileButton
    property alias picker:picker
    readonly property string sessionTime:{
        const t=launcher.currentSession?.seconds
        if(t===undefined || t===null)return ""
        const pad=n=>String(n).padStart(2,"0")
        return (t>=3600?Math.floor(t/3600)+":":"")+pad(Math.floor(t/60)%60)+":"+pad(t%60)
    }
    readonly property real u: Math.min(width/753,height/492,1.45)
    readonly property bool en:launcher.english
    readonly property var profile:launcher.byKey(launcher.game)
    readonly property string name:profile.custom?profile.title:(en?"No profile":"Bez profilu")
    readonly property bool launching:launcher.task==="game"
    onVisibleChanged:if (!visible) picker.close()
    function choose(versions) {
        if (launcher.busy) return
        launcher.tap()
        picker.versions=versions
        picker.open()
    }
    Landscape {
        id:hero
        width:parent.width;height:parent.height-144*home.u
        unit:home.u
        effects:launcher.effects
        playing:launcher.animate && !picker.visible && !launcher.inGame
        onTextureChanged:if(texture && visible) fadeIn.restart()
        onVisibleChanged:if(visible && texture) fadeIn.restart()
        NumberAnimation {id:fadeIn;target:hero;property:"opacity";from:0.18;to:1;duration:360;easing.type:Easing.OutCubic}
    }
    Column {
        id:caption
        x:29*home.u;anchors.bottom:hero.bottom;anchors.bottomMargin:23*home.u
        Reveal {target:caption;delay:50}
        Row {
            spacing:9*home.u
            Label {
                text:"MINECRAFT JAVA EDITION";color:"#e4e4e4"
                font.pixelSize:10*home.u;font.weight:Font.DemiBold;font.letterSpacing:1.55*home.u
            }
        }
        Label {
            text:"borai";color:"white";height:60*home.u
            font.pixelSize:50*home.u;font.weight:Font.Bold;font.letterSpacing:-1.9*home.u
        }
        Row {
            spacing:15*home.u
            Repeater {
                model:[["layers","Fabric"],["coffee","Java "+(home.profile.major||"")],["memory",launcher.memory+" GB RAM"]]
                Row {
                    required property var modelData
                    spacing:5*home.u
                    Glyph {text:modelData[0];font.pixelSize:16*home.u;color:"#c4c4c4";anchors.verticalCenter:parent.verticalCenter}
                    Label {text:modelData[1];font.pixelSize:12*home.u;color:"#dfdfdf"}
                }
            }
        }
    }
    Rectangle {
        id:launchCard
        property bool dismissed:false
        readonly property bool warning:launcher.crashed && !dismissed
        Connections {
            target:launcher
            function onCurrentSessionChanged() {if(!launcher.crashed)launchCard.dismissed=false}
            function onGameChanged() {launchCard.dismissed=false}
        }
        readonly property string step:launcher.launchStep
        readonly property var assets:step.replace(/,/g,"").match(/(\d+)\s*\/\s*(\d+)/)
        x:18*home.u;y:x;width:hero.width-2*x;height:59*home.u
        opacity:home.launching || warning?1:0;visible:opacity>0
        Behavior on opacity {NumberAnimation {duration:160}}
        radius:15*home.u;color:"#e60b0b0b"
        Glyph {
            x:16*home.u;anchors.verticalCenter:parent.verticalCenter
            text:home.launching?"deployed_code":"error_outline";font.pixelSize:24*home.u
        }
        Label {
            x:54*home.u;width:viewLog.x-x-12
            anchors.verticalCenter:parent.verticalCenter;font.pixelSize:14*home.u
            text:home.launching?(launcher.localize(launchCard.step)||(home.en?"Starting Minecraft…":"Uruchamiam Minecrafta…")):
                (home.en?"Minecraft exited with code ":"Minecraft zakończył działanie z kodem ")+(launcher.currentSession?.exit??"")
        }
        Rectangle {
            visible:home.launching && !!launchCard.assets
            anchors.bottom:parent.bottom;anchors.bottomMargin:9*home.u;x:54*home.u
            width:parent.width-x-viewLog.width-28*home.u;height:2*home.u;radius:2;color:"#35ffffff"
            Rectangle {
                height:parent.height;radius:2;color:"white"
                width:launchCard.assets?parent.width*Number(launchCard.assets[1])/Number(launchCard.assets[2]):0
                Behavior on width {NumberAnimation {duration:125}}
            }
        }
        Action {
            id:viewLog;anchors.right:parent.right;anchors.rightMargin:(dismiss.visible?53:10)*home.u;anchors.verticalCenter:parent.verticalCenter
            text:home.en?"View logs":"Pokaż logi";iconName:"terminal";size:13
            onClicked:launcher.navigate(2)
        }
        Action {
            id:dismiss;visible:launchCard.warning && !home.launching
            anchors.right:parent.right;anchors.rightMargin:6*home.u;anchors.verticalCenter:parent.verticalCenter
            plain:true;iconName:"close";tip:home.en?"Dismiss":"Zamknij"
            onClicked:launchCard.dismissed=true
        }
    }
    component Selector: QQ.AbstractButton {
        id:selector
        property bool rightSide:false
        width:home.width/2-36*home.u;height:46*home.u
        Reveal {target:selector;delay:115}
        scale:pressed?0.97:1
        Behavior on scale {NumberAnimation {duration:185;easing.type:Easing.OutCubic}}
        y:hero.height+21*home.u
        hoverEnabled:true;focusPolicy:Qt.StrongFocus;enabled:!launcher.busy
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        background:Canvas {
            property color ink:selector.rightSide?(selector.hovered?"#ffffff":"#ededed"):(selector.hovered?"#292929":"#161616")
            property color edge:selector.visualFocus?"#adadad":"transparent"
            Behavior on ink {ColorAnimation {duration:180}}
            Behavior on edge {ColorAnimation {duration:180}}
            onInkChanged:requestPaint()
            onEdgeChanged:requestPaint()
            onWidthChanged:requestPaint()
            onHeightChanged:requestPaint()
            onPaint:{
                const c=getContext("2d")
                c.reset()
                if(selector.rightSide) {c.translate(width,0);c.scale(-1,1)}
                const w=width-1,h=height-1,r=height*0.36
                c.beginPath()
                c.moveTo(r,1)
                c.lineTo(w-2.25*r,1)
                c.bezierCurveTo(w-1.32*r,1,w-1.39*r,h*0.38,w-0.54*r,h*0.68)
                c.bezierCurveTo(w-0.15*r,h*0.86,w-0.33*r,h,w-r,h)
                c.lineTo(r,h)
                c.quadraticCurveTo(1,h,1,h-r)
                c.lineTo(1,r)
                c.quadraticCurveTo(1,1,r,1)
                c.closePath()
                c.fillStyle=ink;c.fill();c.strokeStyle=edge;c.stroke()
            }
        }
        Glyph {
            anchors.verticalCenter:parent.verticalCenter
            x:selector.rightSide?parent.width-width-15*home.u:15*home.u
            text:"expand_more";font.pixelSize:19*home.u;color:selector.rightSide?"#505050":"#bdbdbd"
            rotation:picker.visible&&picker.versions===selector.rightSide?180:0
            Behavior on rotation {NumberAnimation {duration:240;easing.type:Easing.OutCubic}}
        }
        contentItem:Item {
            Column {
                anchors.centerIn:parent
                anchors.horizontalCenterOffset:(selector.rightSide?5:-5)*home.u
                width:parent.width-78*home.u
                Label {
                    width:parent.width;height:14*home.u
                    horizontalAlignment:Text.AlignHCenter
                    text:selector.rightSide?(home.en?"GAME VERSION":"WERSJA GRY"):(home.en?"PROFILE":"PROFIL")
                    font.pixelSize:9*home.u;font.letterSpacing:1.35*home.u;font.weight:Font.DemiBold
                    color:selector.rightSide?"#616161":"#ababab"
                }
                Label {
                    id:value
                    width:parent.width;height:20*home.u
                    horizontalAlignment:Text.AlignHCenter
                    text:selector.text;font.pixelSize:15*home.u;font.weight:Font.DemiBold
                    color:selector.rightSide?"#161616":"#f5f5f5"
                    onTextChanged:if (visible && launcher.animate) changed.restart()
                    NumberAnimation {id:changed;target:value;property:"opacity";from:0.15;to:1;duration:240}
                }
            }
        }
    }
    Selector {
        id:profileButton;text:home.name
        Accessible.name:home.en?"Minecraft profile":"Profil Minecraft"
        onClicked:home.choose(false)
    }
    Selector {
        id:versionButton;anchors.right:parent.right;rightSide:true
        text:launcher.version
        Accessible.name:(home.en?"Game version ":"Wersja gry ")+text
        onClicked:home.choose(true)
    }
    QQ.AbstractButton {
        id:play
        Reveal {target:play;distance:8;delay:60}
        containmentMask:QtObject {
            function contains(point:point):bool {
                return Math.hypot(point.x-play.width/2,point.y-play.height/2)<=play.width/2
            }
        }
        anchors.horizontalCenter:parent.horizontalCenter
        y:hero.height+8*home.u-height/2
        width:114*home.u;height:width;hoverEnabled:true;focusPolicy:Qt.StrongFocus
        text:launcher.inGame?(home.en?"Live logs":"Logi na żywo"):
             home.en?(launcher.player?"Play":"Sign in"):(launcher.player?"Graj":"Zaloguj")
        Accessible.name:text
        enabled:!launcher.busy && launcher.items.length>0
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        Hint {visible:play.hovered;text:play.Accessible.name}
        background:Item {
            Rectangle {
                anchors.centerIn:parent;width:parent.width-10*home.u;height:width;radius:width/2
                color:"#111111";border.color:play.visualFocus||play.hovered?"white":"#555555"
                border.width:play.visualFocus?2:0
                Behavior on border.color {ColorAnimation {duration:200}}
            }
            PlayPulse {
                id:heartbeat
                anchors.centerIn:parent;width:88*home.u;height:width
                running:home.visible && launcher.animate && launcher.effects.pulse && play.enabled &&
                        !play.pressed && !picker.visible && !home.launching && !launcher.inGame
            }
        }
        contentItem:Item {
            scale:1+heartbeat.beat*(play.hovered?0.024:0.048)
            Rectangle {
                anchors.centerIn:parent;width:88*home.u;height:width;radius:width/2
                gradient:Gradient {
                    GradientStop {position:0;color:"#ffffff"}
                    GradientStop {position:1;color:play.hovered?"#f5f5f5":"#cecece";Behavior on color {ColorAnimation {duration:180}}}
                }
                scale:play.pressed?0.89:play.hovered?1.07:1
                Behavior on scale {NumberAnimation{duration:245;easing.type:Easing.OutBack}}
                Glyph {
                    anchors.centerIn:parent;visible:!home.launching
                    text:launcher.inGame?"terminal":"play_arrow";font.variableAxes:({"FILL":1});font.pixelSize:41*home.u;color:"#111111"
                    scale:play.hovered?1.12:1
                    Behavior on scale {NumberAnimation {duration:250;easing.type:Easing.OutBack}}
                }
                Glyph {
                    visible:home.launching;anchors.centerIn:parent
                    text:"progress_activity";font.pixelSize:34*home.u;color:"#111111"
                    RotationAnimation on rotation {running:home.launching&&home.visible;from:0;to:360;duration:900;loops:Animation.Infinite}
                }
            }
        }
        onClicked:{launcher.tap();launcher.call("game")}
    }
    Rectangle {
        id:footer
        anchors.bottom:parent.bottom;width:parent.width;height:62*home.u;radius:18*home.u;color:"#191919"
        Reveal {target:footer;delay:165;distance:9}
        QQ.AbstractButton {
            width:parent.width/3;height:parent.height;hoverEnabled:true
            Accessible.name:home.en?"Account":"Konto"
            HoverHandler {cursorShape:Qt.PointingHandCursor}
            id:playerButton
            background:Rectangle {
                radius:footer.radius;color:parent.hovered||parent.visualFocus?"#0fffffff":"transparent"
                Behavior on color {ColorAnimation {duration:160}}
            }
            contentItem:Item {
                Image {
                    x:16*home.u;anchors.verticalCenter:parent.verticalCenter;width:40*home.u;height:width
                    scale:playerButton.pressed?0.93:playerButton.hovered?1.09:1
                    Behavior on scale {NumberAnimation {duration:235;easing.type:Easing.OutBack}}
                    source:"art/avatar.svg";sourceSize.width:88;sourceSize.height:88
                }
                Column {
                    x:69*home.u;anchors.verticalCenter:parent.verticalCenter;width:parent.width-x-10;spacing:2*home.u
                    Label {width:parent.width;text:launcher.player||(home.en?"Sign in":"Zaloguj się");font.pixelSize:14*home.u;font.weight:Font.DemiBold}
                    Label {text:home.en?"Microsoft account":"Konto Microsoft";font.pixelSize:11*home.u;color:"#adadad"}
                }
            }
            onClicked:launcher.navigate(1)
        }
        Label {
            anchors.centerIn:parent;font.pixelSize:14*home.u;font.weight:Font.DemiBold
            text:launcher.inGame?(home.en?"Playing":"W grze")+(home.sessionTime?"   "+home.sessionTime:""):
                 launcher.crashed&&!home.launching?(home.en?"Game stopped":"Gra przerwana"):home.launching?(home.en?"Starting…":"Uruchamiam…"):launcher.failed?(home.en?"Error":"Błąd"):
                 launcher.player?(home.en?"Ready":"Gotowy"):(home.en?"Signed out":"Wylogowano")
            color:"#eeeeee"
            Rectangle {
                visible:!launcher.crashed && !home.launching && (launcher.inGame || (!!launcher.player&&!launcher.failed))
                anchors.right:parent.left;anchors.rightMargin:10*home.u;anchors.verticalCenter:parent.verticalCenter
                width:6*home.u;height:width;radius:width/2;color:"white"
                Rectangle {
                    anchors.centerIn:parent;width:parent.width*2.35;height:width;radius:width/2;color:"#2bffffff"
                    SequentialAnimation on scale {
                        running:launcher.animate&&visible&&!!launcher.player&&launcher.effects.pulse&&!launcher.inGame
                        loops:Animation.Infinite
                        NumberAnimation {from:0.76;to:1.28;duration:1300;easing.type:Easing.InOutSine}
                        NumberAnimation {from:1.28;to:0.76;duration:1300;easing.type:Easing.InOutSine}
                    }
                }
            }
        }
        Row {
            anchors.horizontalCenter:parent.horizontalCenter;anchors.horizontalCenterOffset:footer.width/3
            anchors.verticalCenter:parent.verticalCenter;spacing:9*home.u
            Action {
                width:48*home.u;height:40*home.u;plain:true;iconSize:21*home.u
                iconName:"folder_open";tip:home.en?"Profile folder":"Folder profilu"
                enabled:!!launcher.folderUrl && !launcher.busy
                onClicked:Qt.openUrlExternally(launcher.folderUrl)
            }
            Action {
                width:48*home.u;height:40*home.u;plain:true;iconSize:21*home.u
                iconName:"extension";tip:home.en?"Profile mods (Ctrl+M)":"Mody profilu (Ctrl+M)"
                enabled:!launcher.busy;onClicked:launcher.openMods()
            }
            Action {
                width:48*home.u;height:40*home.u;plain:true;iconSize:21*home.u
                iconName:"terminal";tip:home.en?"Live logs (Ctrl+L)":"Logi na żywo (Ctrl+L)"
                onClicked:launcher.navigate(2)
            }
        }
    }
    QQ.Popup {
        id:picker
        property bool versions:true
        readonly property var entries:versions?launcher.versions:
            [{create:true,title:home.en?"+  New profile":"+  Nowy profil"}]
            .concat(home.profile.custom?[launcher.byKey("geni:"+launcher.version)]:[])
            .concat(launcher.items.filter(it=>it.custom))
        width:versionButton.width-23*home.u;height:Math.min(home.height*0.65,entries.length*58+16)
        x:versions?home.width-width:0;y:versionButton.y-height-7
        padding:8;focus:true;modal:true
        onOpened:{
            contentItem.currentIndex=Math.max(0,entries.findIndex(it=>it.key===launcher.game))
            contentItem.forceActiveFocus()
        }
        transformOrigin:Item.Bottom
        enter:Transition {
            NumberAnimation {property:"scale";from:0.9;to:1;duration:170;easing.type:Easing.OutCubic}
            NumberAnimation {property:"opacity";from:0;to:1;duration:130}
        }
        exit:Transition {NumberAnimation {property:"opacity";to:0;duration:85}}
        background:Rectangle {color:"#131313";radius:14}
        contentItem:ListView {
            clip:true;model:picker.entries;boundsBehavior:Flickable.StopAtBounds
            keyNavigationWraps:true
            Keys.onReturnPressed:if(currentItem)currentItem.clicked()
            Keys.onEnterPressed:if(currentItem)currentItem.clicked()
            QQ.ScrollBar.vertical:QQ.ScrollBar {}
            delegate:QQ.AbstractButton {
                id:entry
                required property var modelData
                width:ListView.view.width;height:58;hoverEnabled:true
                readonly property bool selected:modelData.key===launcher.game
                text:modelData.create?modelData.title:picker.versions?modelData.key.split(":")[1]:
                     modelData.custom?modelData.title+"   ·   "+modelData.key.split(":")[1]:(home.en?"No profile":"Bez profilu")
                Accessible.name:text
                HoverHandler {cursorShape:Qt.PointingHandCursor}
                background:Rectangle {
                    radius:10;color:entry.hovered || entry.ListView.isCurrentItem?"#2d2d2d":entry.selected?"#202020":"transparent"
                    Behavior on color {ColorAnimation{duration:115}}
                }
                contentItem:Item {
                    Rectangle {
                        x:10;width:36;height:36;radius:11;anchors.verticalCenter:parent.verticalCenter
                        color:entry.modelData.create?"#f1f1f1":"#15ffffff"
                        Glyph {
                            anchors.centerIn:parent;font.pixelSize:21
                            text:entry.modelData.create?"add":picker.versions?"deployed_code":entry.modelData.custom?"folder":"layers"
                            color:entry.modelData.create?"#151515":"#dedede"
                        }
                    }
                    Column {
                        x:58;width:parent.width-x-(entry.modelData.custom?76:36);anchors.verticalCenter:parent.verticalCenter
                        Label {
                            width:parent.width;font.pixelSize:14;font.weight:Font.DemiBold
                            text:entry.modelData.custom?entry.modelData.title:entry.modelData.create?(home.en?"New profile":"Nowy profil"):entry.text
                        }
                        Label {
                            visible:!entry.modelData.create;width:parent.width;font.pixelSize:11;color:"#b0b0b0"
                            text:entry.modelData.create?"":(picker.versions?"Java "+entry.modelData.major:entry.modelData.key.split(":")[1])+
                                 "  ·  "+entry.modelData.ram+" GB RAM"+(launcher.sessions[entry.modelData.key]?.seconds!==undefined?(home.en?"  ·  Playing":"  ·  W grze"):"")
                        }
                    }
                }
                Glyph {anchors.right:parent.right;anchors.rightMargin:entry.modelData.custom?48:12;anchors.verticalCenter:parent.verticalCenter;visible:entry.selected;text:"check";font.pixelSize:19;color:"#eeeeee"}
                Action {
                    visible:!!entry.modelData.custom;plain:true
                    anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter
                    iconName:"edit";iconSize:18;tip:home.en?"Edit profile":"Edytuj profil"
                    onClicked:{const it=entry.modelData;picker.close();launcher.editProfile(it)}
                }
                onClicked:{
                    const it=modelData
                    picker.close();launcher.tap()
                    if(it.create) launcher.editProfile(null)
                    else launcher.select(it)
                }
            }
        }
    }
}
