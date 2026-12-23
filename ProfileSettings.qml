import QtQuick

Item {
    id:panel
    required property var launcher
    readonly property bool en:launcher.english
    property alias verify:repair
    component Section:Rectangle {
        color:"#191919";radius:19
    }
    component Heading:Row {
        property string symbol
        property string title
        spacing:8
        Glyph {text:parent.symbol;color:"#c0c0c0";font.pixelSize:20;anchors.verticalCenter:parent.verticalCenter}
        Label {text:parent.title;font.weight:Font.DemiBold;font.pixelSize:14}
    }
    Section {
        id:summary;width:parent.width;height:Math.min(96,parent.height*0.23)
        Rectangle {
            x:16;anchors.verticalCenter:parent.verticalCenter;color:"#242424";radius:13;width:46;height:46
            Glyph {anchors.centerIn:parent;text:"deployed_code";font.pixelSize:26}
        }
        Column {
            x:77;anchors.verticalCenter:parent.verticalCenter;width:actions.x-x-10
            Label {
                width:parent.width;font.pixelSize:17;font.weight:Font.DemiBold
                text:launcher.picked.custom?launcher.picked.title:"Minecraft Java Edition"
            }
            Label {text:launcher.version+"  ·  Fabric  ·  Java "+(launcher.picked.major||"");color:"#bfbfbf";font.pixelSize:13}
        }
        Row {
            id:actions;anchors.right:parent.right;anchors.rightMargin:15;anchors.verticalCenter:parent.verticalCenter;spacing:7
            Action {
                iconName:"edit";tip:panel.en?"Edit profile":"Edytuj profil"
                visible:!!launcher.picked.custom;enabled:!launcher.busy
                onClicked:launcher.editProfile(launcher.picked)
            }
            Action {
                iconName:"folder_open";tip:panel.en?"Profile folder":"Folder profilu"
                enabled:!!launcher.folderUrl;onClicked:Qt.openUrlExternally(launcher.folderUrl)
            }
            Action {
                id:repair;iconName:"verified";size:13
                text:launcher.task==="verify"?(panel.en?"Checking…":"Sprawdzam…"):(panel.en?"Verify and repair":"Sprawdź i napraw")
                enabled:!launcher.busy&&!launcher.inGame
                onClicked:launcher.call("verify")
            }
        }
    }
    Section {
        id:memory;y:summary.height+12;width:parent.width;height:Math.min(122,parent.height*0.29)
        Heading {x:18;y:15;symbol:"memory";title:panel.en?"RAM limit":"Limit pamięci RAM"}
        Label {
            anchors.right:parent.right;anchors.rightMargin:19;y:15;font.pixelSize:12;color:"#adadad"
            text:panel.en?"Applies on next launch":"Od następnego uruchomienia gry"
        }
        MemoryPicker {
            x:16;width:parent.width-32;anchors.bottom:parent.bottom;anchors.bottomMargin:16
            enabled:!launcher.busy;current:launcher.memory
            onSelected:gb=>launcher.call("settings",[launcher.game,gb])
        }
    }
    Section {
        id:graphics;y:memory.y+memory.height+12;width:parent.width;height:Math.min(124,panel.height*0.30)
        Heading {x:18;y:14;symbol:"tune";title:panel.en?"Graphics presets":"Tryby grafiki"}
        Label {
            anchors.right:parent.right;anchors.rightMargin:19;y:14;font.pixelSize:12;color:"#adadad"
            text:launcher.inGame?(panel.en?"Close the game to change settings":"Zamknij grę, aby zmienić ustawienia"):
                (panel.en?"Replaces custom graphics settings":"Zastępuje własne ustawienia grafiki")
        }
        Row {
            x:16;width:parent.width-32;anchors.bottom:parent.bottom;anchors.bottomMargin:15;spacing:10
            Repeater {
                model:["fast","balanced"]
                Action {
                    id:preset
                    required property string modelData
                    readonly property bool fast:modelData==="fast"
                    width:(graphics.width-42)/2;height:Math.min(53,graphics.height-58)
                    iconName:fast?"speed":"balance";enabled:!launcher.busy&&!launcher.inGame
                    text:fast?(panel.en?"Max FPS":"Maks. FPS"):(panel.en?"Balanced":"Balans")
                    contentItem:Item {
                        Glyph {x:13;anchors.verticalCenter:parent.verticalCenter;text:preset.iconName;font.pixelSize:21}
                        Label {x:43;anchors.verticalCenter:parent.verticalCenter;text:preset.text;font.pixelSize:14;font.weight:Font.DemiBold}
                        Label {
                            anchors.right:parent.right;anchors.rightMargin:15;anchors.verticalCenter:parent.verticalCenter
                            text:(preset.fast?"8":"12")+(panel.en?" chunks":" chunków");font.pixelSize:13;color:"#bcbcbc"
                        }
                    }
                    onClicked:launcher.call("graphics",[modelData])
                }
            }
        }
    }
    Row {
        x:6;anchors.top:graphics.bottom;anchors.topMargin:14;spacing:8
        Heading {anchors.verticalCenter:parent.verticalCenter;symbol:"language";title:panel.en?"Language":"Język";width:120}
        Action {text:"Polski";size:13;brand:!panel.en;onClicked:launcher.english=false}
        Action {text:"English";size:13;brand:panel.en;onClicked:launcher.english=true}
    }
}
