import QtQuick

Row {
    id:row
    required property int current
    signal selected(int gb)
    spacing:6
    height:38
    Repeater {
        model:[2,4,6,8,12,16]
        Action {
            required property int modelData
            width:(row.width-row.spacing*5)/6;height:row.height
            brand:row.current===modelData
            text:modelData+" GB";size:row.width<500?12:14
            onClicked:row.selected(modelData)
        }
    }
}
