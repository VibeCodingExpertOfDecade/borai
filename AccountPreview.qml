import QtQuick

Rectangle {
    id: card
    required property var profile
    required property bool english
    readonly property var capes: profile?.capes || []
    readonly property int count: capes.length
    property int index: -1
    onCapesChanged:index=capes.length && capes[0].active ? 0 : -1
    readonly property var chosen: capes[index] || null
    readonly property bool back: Math.cos(model.angle*Math.PI/180)<0
    property alias avatar:model
    function cycle(step) {
        const first=capes[0].active?0:-1
        const options=count-first
        index=first+(index-first+step+options)%options
        model.turn(index<0?24:158)
    }
    radius:18
    gradient:Gradient {
        GradientStop {position:0;color:"#242424"}
        GradientStop {position:0.74;color:"#121212"}
        GradientStop {position:1;color:"#191919"}
    }
    Label {
        x:18;y:13;height:30;width:parent.width-77
        text:(card.english?"Skin":"Skórka")+"   ·   "+(card.profile?.slim?"Slim":card.english?"Classic":"Klasyczna")
        color:"#d0d0d0";font.pixelSize:13
    }
    Action {
        anchors.right:parent.right;anchors.rightMargin:12;y:9
        width:38;height:36;plain:true;iconName:"360";iconSize:25
        tip:card.back?(card.english?"Show front":"Pokaż przód"):(card.english?"Show back":"Pokaż tył")
        enabled:model.ready
        onClicked:model.turn(card.back?24:158)
    }
    Rectangle {
        id:shadow
        anchors.horizontalCenter:parent.horizontalCenter
        width:Math.min(model.height*0.56,model.width*0.84);height:width;radius:width/2
        y:model.y+model.height/2+Math.min(model.width/24,model.height/36)*16-height/2
        transform:Scale {origin.y:shadow.height/2;yScale:0.13}
        color:"#85000000";visible:model.ready
    }
    PlayerPreview {
        id:model
        x:10;y:43;width:parent.width-20;height:controls.y-y-8
        slim:!!card.profile?.slim
        skinUrl:card.profile?.skin || ""
        capeUrl:card.chosen?.url || ""
    }
    Label {
        anchors.centerIn:model;width:parent.width-36
        horizontalAlignment:Text.AlignHCenter;wrapMode:Text.WordWrap
        visible:!model.ready;color:"#bdbdbd";font.pixelSize:14
        text:model.loading?(card.english?"Loading skin…":"Wczytuję skórkę…"):
            (card.english?"Skin unavailable. Try refreshing.":"Skórka niedostępna. Kliknij Odśwież.")
    }
    Item {
        id:controls;anchors.bottom:parent.bottom;width:parent.width;height:68
        Rectangle {x:16;width:parent.width-32;height:1;color:"#28ffffff"}
        readonly property bool canCycle:card.count>1 || (card.count===1 && !card.capes[0].active)
        Action {
            x:10;anchors.verticalCenter:parent.verticalCenter;visible:controls.canCycle
            iconName:"chevron_left";plain:true;tip:card.english?"Previous cape":"Poprzednia peleryna"
            onClicked:card.cycle(-1)
        }
        Column {
            anchors.centerIn:parent;width:parent.width-96;spacing:2
            Label {
                width:parent.width;horizontalAlignment:Text.AlignHCenter;font.pixelSize:12;color:"#acacac"
                text:card.chosen?(card.english?"Cape ":"Peleryna ")+(card.index+1)+" / "+card.count+
                    (card.chosen.active?(card.english?"  ·  Active":"  ·  Aktywna"):(card.english?"  ·  Preview":"  ·  Podgląd")):
                    (card.english?"Capes":"Peleryny")+"  ·  "+card.count
            }
            Label {
                width:parent.width;horizontalAlignment:Text.AlignHCenter;font.pixelSize:15;font.weight:Font.DemiBold
                text:model.capeFailed?(card.english?"Cape unavailable":"Błąd peleryny"):
                    card.chosen?(card.chosen.name || (card.english?"Minecraft cape":"Peleryna Minecraft")):
                    (card.english?"No cape equipped":"Bez peleryny")
            }
        }
        Action {
            anchors.right:parent.right;anchors.rightMargin:10;anchors.verticalCenter:parent.verticalCenter
            visible:controls.canCycle;iconName:"chevron_right";plain:true
            tip:card.english?"Next cape":"Następna peleryna"
            onClicked:card.cycle(1)
        }
    }
}
