import QtQuick

// Only small points move. The landscape and the glass stay cached.
Item {
    id: dust
    required property bool animate
    Repeater {
        model:18
        Rectangle {
            id: speck
            required property int index
            readonly property int period: 4600+(index*1597)%5100
            property real phase: 0
            width: index%5===0 ? 3 : 1.6
            height: width
            radius: width/2
            color: "white"
            x: dust.width*(0.05+((index*47)%97)/108)+Math.sin(phase*5+index)*9
            y: dust.height*(0.36+((index*31)%53)/95-phase*0.33)
            opacity: Math.sin(phase*Math.PI)*(index%3===0?0.76:0.43)
            SequentialAnimation on phase {
                running:dust.visible && dust.animate
                PauseAnimation {duration:speck.index*75}
                NumberAnimation {from:0;to:1;duration:speck.period;loops:Animation.Infinite}
            }
            Rectangle {
                visible:speck.width>2
                anchors.centerIn:parent;width:8;height:8;radius:4;color:"#1bffffff";antialiasing:true
            }
        }
    }
}
