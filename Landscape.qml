import QtQuick

Cover {
    id:scene
    required property var effects
    required property bool playing
    property alias lake:water
    property alias sky:night
    NightSky {
        id:night
        banner:scene
        anchors.fill:parent
        visible:!!scene.texture
        playing:scene.playing
        mist:scene.effects.mist
    }
    Water {
        id:water
        objectName:"lake"
        banner:scene
        speed:[0,0.55,1,1.55][scene.effects.waterSpeed]
        running:scene.playing
    }
    Mist {
        width:parent.width;height:parent.height*0.21
        y:water.shore-height*0.84
        opacity:0.56
        visible:scene.effects.mist
        running:scene.playing
    }
    Dust {
        x:parent.width*0.05;width:parent.width*0.9;height:parent.height*0.47
        y:water.shore-height*0.55
        opacity:0.71
        visible:scene.effects.specks
        animate:scene.playing
    }
}
