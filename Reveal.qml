import QtQuick

// Attach to an item to stagger its entrance each time the view is shown.
QtObject {
    id: reveal
    required property Item target
    property int delay: 0
    property real distance: 14
    property real progress: 0
    property Translate offset: Translate {y:(1-reveal.progress)*reveal.distance}
    property SequentialAnimation entrance: SequentialAnimation {
        running: reveal.target.visible
        PauseAnimation {duration:reveal.delay}
        NumberAnimation {target:reveal;property:"progress";from:0;to:1;duration:380;easing.type:Easing.OutCubic}
    }
    property Connections watch: Connections {
        target: reveal.target
        function onVisibleChanged() {if (!reveal.target.visible) reveal.progress=0}
    }
    Component.onCompleted: {
        target.opacity=Qt.binding(()=>progress)
        target.transform.push(offset)
    }
}
