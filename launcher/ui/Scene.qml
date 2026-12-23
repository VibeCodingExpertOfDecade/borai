import QtQuick

Item {
    id: scene
    required property bool shown
    enabled: shown
    opacity: shown?1:0
    visible: shown || opacity>0
    transform: Translate {y:(1-scene.opacity)*14}
    Behavior on opacity { NumberAnimation { duration:scene.shown?235:120;easing.type:Easing.OutCubic } }
}
