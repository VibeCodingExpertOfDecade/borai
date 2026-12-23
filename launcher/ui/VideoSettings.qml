import QtQuick

Item {
    id:panel
    required property var launcher
    property var values:({})
    property var choices:({})
    property string profile:""
    readonly property var options:[
        ["renderDistance",(launcher.english?"Render distance":"Zasięg widzenia"),"landscape"],
        ["simulationDistance",(launcher.english?"Simulation distance":"Zasięg symulacji"),"grid_view"],
        ["maxFps",(launcher.english?"FPS limit":"Limit FPS"),"speed"],
        ["particles",(launcher.english?"Particles":"Cząsteczki"),"grain",[(launcher.english?"All":"Wszystkie"),(launcher.english?"Reduced":"Mniej"),"Minimum"]],
        ["mipmapLevels",(launcher.english?"Mipmap levels":"Poziom mipmap"),"layers"],
        ["biomeBlendRadius",(launcher.english?"Biome blend":"Mieszanie biomów"),"forest",[(launcher.english?"Off":"Wył."),"3 × 3","5 × 5","7 × 7","9 × 9","11 × 11","13 × 13","15 × 15"]],
        ["entityDistanceScaling",(launcher.english?"Entity distance":"Zasięg obiektów"),"view_in_ar"],
        ["enableVsync",(launcher.english?"VSync":"Synchronizacja pionowa"),"monitor"],
        ["entityShadows",(launcher.english?"Entity shadows":"Cienie obiektów"),"contrast"],
        ["ao",(launcher.english?"Smooth lighting":"Płynne oświetlenie"),"light_mode"]
    ]
    function load() {
        profile=""
        launcher.call("video",[launcher.game])
    }
    function receive(result) {
        profile=result.game
        choices=result.choices
        values=result.video
    }
    function save(key,value) {
        if (profile===launcher.game && !launcher.busy)
            launcher.call("video",[profile,key,value])
    }
    Grid {
        id:grid
        anchors.fill:parent;columns:2;spacing:10
        visible:panel.profile===launcher.game
        Repeater {
            model:panel.options
            OptionTile {
                required property var modelData
                readonly property string key:modelData[0]
                objectName:key
                width:(grid.width-grid.spacing)/2;height:(grid.height-4*grid.spacing)/5
                title:modelData[1];symbol:modelData[2]
                choices:panel.choices[key]||[]
                current:panel.values[key]||""
                saving:launcher.busy
                labels:key==="entityDistanceScaling"?choices.map(n=>Math.round(Number(n)*100)+"%"):
                       key==="maxFps"?choices.map(n=>n==="260"?(launcher.english?"Unlimited":"Bez limitu"):n):modelData[3]||[]
                onChange:choice=>panel.save(key,choice)
            }
        }
    }
    Label {
        anchors.centerIn:parent;visible:!grid.visible
        text:launcher.busy?(launcher.english?"Loading settings…":"Wczytuję ustawienia…"):(launcher.english?"Could not load profile settings.":"Nie udało się odczytać ustawień profilu.")
    }
}
