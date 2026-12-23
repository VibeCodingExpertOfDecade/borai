import QtQuick
import QtQuick.Controls as QQ

Item {
    id: login
    required property var launcher
    property alias play: primary
    property alias remember: remember
    property alias copyButton: copyButton
    property alias cancel: cancel
    signal signIn()
    signal cancelSignIn()
    readonly property bool signing: launcher.task==="login"
    readonly property bool codeReady: signing && !!launcher.deviceCode
    readonly property bool reconnect: launcher.remembered && !launcher.player
    readonly property bool compact: height<665
    readonly property real unit: Math.min(height/716,width/996,1.3)

    Glass { id:glass;anchors.fill:parent;corner:launcher.corner }
    Landscape {
        x:glass.split;width:parent.width-x;height:parent.height
        sidePanel:true;recess:false;unit:login.unit;corner:launcher.corner
        effects:launcher.effects
        playing:launcher.animate
    }
    MouseArea {
        anchors.fill:parent
        onPressed:launcher.startSystemMove()
        onDoubleClicked:launcher.visibility===Window.Maximized?launcher.showNormal():launcher.showMaximized()
    }
    Row {
        anchors.right:parent.right;anchors.rightMargin:17; y:13;spacing:2
        Action {plain:true;iconName:"remove";tip:(launcher.english?"Minimize":"Minimalizuj");onClicked:launcher.showMinimized()}
        Action {plain:true;iconName:launcher.visibility===Window.Maximized?"close_fullscreen":"open_in_full";iconSize:17;tip:launcher.visibility===Window.Maximized?(launcher.english?"Restore":"Przywróć"):(launcher.english?"Maximize":"Maksymalizuj");onClicked:launcher.visibility===Window.Maximized?launcher.showNormal():launcher.showMaximized()}
        Action {plain:true;iconName:"close";tip:(launcher.english?"Close":"Zamknij");onClicked:Qt.quit()}
    }
    component Field: QQ.AbstractButton {
        id: field
        property string symbol
        property string suffix: "chevron_right"
        property color tint: "#c3c3c3"
        width:parent.width;height:Math.round(56*login.unit)
        hoverEnabled:true
        focusPolicy:Qt.StrongFocus
        scale:pressed?0.98:hovered?1.014:1
        Behavior on scale {NumberAnimation {duration:190;easing.type:Easing.OutCubic}}
        Accessible.name:text
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        background:Rectangle {
            radius:18*login.unit
            color:field.pressed?"#222222":field.hovered?"#503d3d3d":"#492e2e2e"
            border.color:field.visualFocus?"#dadada":"transparent"
            Behavior on color {ColorAnimation{duration:120}}
            Behavior on border.color {ColorAnimation {duration:185}}
        }
        contentItem:Item {
            Glyph {x:18;text:field.symbol;font.pixelSize:21;color:field.tint;anchors.verticalCenter:parent.verticalCenter}
            Label {
                x:53;width:parent.width-x-44;anchors.verticalCenter:parent.verticalCenter
                text:field.text;font.pixelSize:login.compact?14:15;color:"#ebebeb"
            }
            Glyph {anchors.right:parent.right;anchors.rightMargin:16;anchors.verticalCenter:parent.verticalCenter;text:field.suffix;color:"#a7a7a7";font.pixelSize:20}
        }
    }
    Item {
        width:glass.split;height:parent.height
        Item {
            id:layout
            width:Math.min(parent.width*0.82,465*login.unit)
            height:Math.round(716*login.unit)
            anchors.centerIn:parent
            Column {
                id:wordmark
                y:38*login.unit;width:parent.width;spacing:4*login.unit
                Reveal {target:wordmark}
                Emblem {anchors.horizontalCenter:parent.horizontalCenter;width:78*login.unit;height:width}
                Label {
                    width:parent.width;horizontalAlignment:Text.AlignHCenter
                    text:"borai";font.pixelSize:Math.round(39*login.unit)
                    font.letterSpacing:-1.3*login.unit;font.weight:Font.Bold;color:"white"
                }
            }
            Column {
                id:guidance
                Reveal {target:guidance;delay:50}
                y:183*login.unit;width:parent.width;spacing:0
                Label {
                    width:parent.width;horizontalAlignment:Text.AlignHCenter;color:"#cdcdcd"
                    font.pixelSize:Math.round(16*login.unit)
                    text:login.signing?(launcher.english?"Enter the code on the Microsoft website":"Wpisz kod na stronie Microsoft"):login.reconnect?(launcher.english?"Sign in again":"Zaloguj się ponownie"):(launcher.english?"Sign in to your Microsoft account":"Zaloguj się do konta Microsoft")
                }
                Label {
                    width:parent.width;horizontalAlignment:Text.AlignHCenter;color:"#b2b2b2"
                    font.pixelSize:Math.round(16*login.unit)
                    text:login.signing?launcher.verificationUri.replace("https://",""):(launcher.english?"to launch Minecraft":"i uruchom Minecrafta")
                }
                Glyph {
                    text:"keyboard_arrow_down";color:"#bfbfbf"
                    anchors.horizontalCenter:parent.horizontalCenter;font.pixelSize:23*login.unit
                    transform:Translate {
                        SequentialAnimation on y {
                            running:login.visible&&launcher.animate
                            loops:Animation.Infinite
                            NumberAnimation {from:0;to:4;duration:850;easing.type:Easing.InOutSine}
                            NumberAnimation {from:4;to:0;duration:850;easing.type:Easing.InOutSine}
                        }
                    }
                }
            }
            Item {
                id:form
                Reveal {target:form;delay:110}
                width:Math.min(parent.width,382*login.unit)
                anchors.horizontalCenter:parent.horizontalCenter
                y:274*login.unit;height:260*login.unit
                Field {
                    text:launcher.customApp?(launcher.english?"Custom Microsoft app":"Własna aplikacja Microsoft"):(launcher.english?"Microsoft account":"Konto Microsoft")
                    symbol:"person";suffix:"settings"
                    enabled:!launcher.busy
                    onClicked:launcher.page=1
                }
                Field {
                    id:copyButton
                    y:77*login.unit
                    text:login.codeReady?launcher.deviceCode:login.signing?(launcher.english?"Getting a code…":"Pobieranie kodu…"):
                         login.reconnect?(launcher.english?"Remembered account":"Zapamiętane konto"):(launcher.english?"One-time sign-in code":"Jednorazowy kod logowania")
                    symbol:login.reconnect?"verified":"lock"
                    suffix:login.codeReady?(copied.running?"check":"content_copy"):""
                    enabled:login.codeReady
                    opacity:enabled?1:0.72
                    Accessible.name:login.codeReady?(launcher.english?"Copy sign-in code":"Kopiuj kod logowania"):text
                    TextInput {
                        id:clipboard
                        visible:false;readOnly:true
                        text:login.codeReady?launcher.deviceCode:""
                        onTextChanged:copied.stop()
                    }
                    onClicked:{
                        clipboard.selectAll()
                        clipboard.copy()
                        clipboard.deselect()
                        copied.restart()
                    }
                    Timer {id:copied;interval:1600}
                }
                QQ.AbstractButton {
                    id:remember
                    y:151*login.unit;x:9;width:parent.width-18;height:32*login.unit
                    visible:!login.signing&&!login.reconnect
                    enabled:!launcher.busy;hoverEnabled:true;focusPolicy:Qt.StrongFocus
                    Accessible.role:Accessible.CheckBox;Accessible.name:(launcher.english?"Remember me":"Zapamiętaj mnie")
                    Accessible.checked:launcher.rememberNext
                    onClicked:launcher.rememberNext=!launcher.rememberNext
                    HoverHandler {cursorShape:Qt.PointingHandCursor}
                    contentItem:Row {
                        spacing:11
                        Rectangle {
                            width:21*login.unit;height:width;radius:5;anchors.verticalCenter:parent.verticalCenter
                            color:launcher.rememberNext?"white":"#161616"
                            Behavior on color {ColorAnimation {duration:145}}
                            border.color:remember.visualFocus||remember.hovered?"white":"#a8a8a8"
                            Glyph {
                                scale:launcher.rememberNext?1:0
                                Behavior on scale {NumberAnimation {duration:220;easing.type:Easing.OutBack}}
                                text:"check";anchors.centerIn:parent;font.pixelSize:17*login.unit;color:"#121212"}
                        }
                        Label {text:(launcher.english?"Remember me":"Zapamiętaj mnie");color:"#cdcdcd";font.pixelSize:login.compact?13:14;anchors.verticalCenter:parent.verticalCenter}
                    }
                }
                Label {
                    y:151*login.unit;width:parent.width;height:32*login.unit
                    visible:login.signing||login.reconnect
                    color:"#d6d6d6";font.pixelSize:login.compact?12:14;horizontalAlignment:Text.AlignHCenter
                    text:login.codeReady?(launcher.english?"Code expires in ":"Kod ważny przez ")+Math.floor(launcher.remaining/60)+":"+String(launcher.remaining%60).padStart(2,"0"):
                         launcher.busy?(launcher.english?"Waiting for Microsoft…":"Czekam na odpowiedź Microsoft…"):(launcher.english?"This device remembers your account":"Konto jest zapamiętane na tym komputerze")
                }
                Action {
                    id:primary
                    y:203*login.unit;width:parent.width;height:56*login.unit
                    brand:true;ink:"#121212";size:Math.round(17*login.unit)
                    enabled:login.signing?login.codeReady:!launcher.busy&&launcher.items.length>0
                    text:login.signing?(launcher.english?"Open Microsoft":"Otwórz Microsoft"):launcher.task==="refresh"?(launcher.english?"Refreshing session…":"Odnawiam sesję…"):
                         login.reconnect?(launcher.english?"Reconnect":"Połącz ponownie"):(launcher.english?"Sign in with Microsoft":"Zaloguj przez Microsoft")
                    iconName:login.signing?"open_in_new":"login"
                    background:Item {
                        Repeater {
                            model:5
                            Rectangle {
                                required property int index
                                anchors.fill:parent;anchors.margins:-(index+1)*3
                                radius:18*login.unit+(index+1)*3;color:"white";opacity:(5-index)*(primary.hovered?0.021:0.008)
                                Behavior on opacity {NumberAnimation {duration:240}}
                            }
                        }
                        Rectangle {
                            anchors.fill:parent;radius:18*login.unit;border.color:primary.visualFocus?"white":"#aeaeae"
                            border.width:primary.visualFocus?2:0
                            gradient:Gradient {
                                GradientStop {position:0;color:"white"}
                                GradientStop {position:1;color:primary.hovered?"#eeeeee":"#c7c7c7";Behavior on color {ColorAnimation {duration:200}}}
                            }
                        }
                    }
                    onClicked:{
                        if (login.signing) Qt.openUrlExternally(launcher.verificationUri)
                        else if (login.reconnect) launcher.call("refresh",[])
                        else login.signIn()
                    }
                }
                Label {
                    y:274*login.unit;width:parent.width;horizontalAlignment:Text.AlignHCenter
                    text:login.signing?(launcher.english?"Keep your code private.":"Nie udostępniaj kodu innym osobom."):login.reconnect?"":launcher.customApp?(launcher.english?"Signing in with your own Microsoft app":"Logowanie przez własną aplikację Microsoft"):(launcher.english?"Device code sign-in via mcauth3":"Logowanie kodem urządzenia przez mcauth3")
                    color:"#a8a8a8";font.pixelSize:login.compact?10:11
                }
            }
        }
        Label {
            x:30;anchors.bottom:parent.bottom;anchors.bottomMargin:login.compact?23:30
            text:"© borai";color:"#afafaf";font.pixelSize:12;font.weight:Font.DemiBold
        }
        Action {
            plain:true;size:13
            x:125;anchors.bottom:parent.bottom;anchors.bottomMargin:login.compact?10:18
            text:launcher.english?"EN":"PL"
            tip:launcher.english?"Polski":"English"
            onClicked:launcher.english=!launcher.english
        }
        Action {
            id:cancel
            anchors.right:parent.right;anchors.rightMargin:16
            anchors.bottom:parent.bottom;anchors.bottomMargin:login.compact?10:18
            plain:true;size:13;ink:"#cfcfcf"
            text:login.signing?(launcher.english?"Cancel":"Anuluj"):(launcher.english?"Open launcher":"Przejdź do launchera")
            iconName:login.signing?"close":"arrow_forward"
            enabled:login.signing?!launcher.cancelling:!launcher.busy
            onClicked:if(login.signing) login.cancelSignIn();else launcher.page=0
        }
    }
}
