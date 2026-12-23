import QtQuick

Item {
    id:panel
    required property var launcher
    readonly property var effects:launcher.effects
    Landscape {
        id:sample
        width:parent.width*0.49;height:parent.height-44
        unit:0.78;recess:false
        effects:panel.effects
        playing:launcher.animate
    }
    Label {
        y:sample.height+11;width:sample.width;horizontalAlignment:Text.AlignHCenter
        color:"#bdbdbd";font.pixelSize:13
        text:panel.effects.waterSpeed?(launcher.english?"Click the water to make ripples.":"Kliknij wodę, żeby wywołać fale."):(launcher.english?"Water animation is off.":"Animacja wody jest wyłączona.")
    }
    Column {
        id:controls
        anchors.right:parent.right;width:parent.width*0.49;height:parent.height;spacing:10
        OptionTile {
            objectName:"waterSpeed"
            width:controls.width;height:(controls.height-50)/6
            title:(launcher.english?"Water motion":"Ruch wody");symbol:"water"
            choices:["0","1","2","3"];labels:[(launcher.english?"Off":"Wył."),(launcher.english?"Calm":"Spokojny"),(launcher.english?"Normal":"Normalny"),(launcher.english?"Fast":"Szybki")]
            current:String(panel.effects.waterSpeed)
            onChange:choice=>panel.effects.waterSpeed=Number(choice)
        }
        Repeater {
            model:[["mist",(launcher.english?"Mist":"Mgła nad wodą"),"foggy"],["specks",(launcher.english?"Fireflies":"Świetliki"),"auto_awesome"],
                   ["pulse",(launcher.english?"Play button pulse":"Pulsowanie przycisku gry"),"radio_button_checked"],["gameSounds",(launcher.english?"Minecraft menu sounds":"Dźwięki menu w grze"),"music_note"],
                   ["sound",(launcher.english?"Launcher sounds":"Dźwięki launchera"),"volume_up"]]
            OptionTile {
                required property var modelData
                objectName:modelData[0]
                width:controls.width;height:(controls.height-50)/6
                title:modelData[1];symbol:modelData[2]
                current:String(panel.effects[modelData[0]])
                choices:["false","true"]
                onChange:choice=>{
                    panel.effects[modelData[0]]=choice==="true"
                    launcher.tap()
                }
            }
        }
    }
}
