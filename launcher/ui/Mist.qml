import QtQuick

// Each bank is painted once and moved as a texture.
Item {
    id: fog
    clip:true
    required property bool running
    Repeater {
        model:3
        Canvas {
            id:bank
            required property int index
            width:fog.width*(index===1?0.57:0.43)
            height:fog.height*(index===2?0.51:0.85)
            x:fog.width*[0.01,0.24,0.53][index]
            y:fog.height*[0.11,0,0.45][index]
            onWidthChanged:requestPaint()
            onHeightChanged:requestPaint()
            onPaint:{
                const c=getContext("2d")
                c.reset()
                c.scale(width,height)
                for(let i=0;i<6;i++) {
                    const x=0.28+i*0.085, y=0.5+Math.sin(i*2.3+index)*0.1
                    const mist=c.createRadialGradient(x,y,0,x,y,0.27)
                    mist.addColorStop(0,"#16ffffff")
                    mist.addColorStop(1,"#00ffffff")
                    c.fillStyle=mist;c.fillRect(0,0,1,1)
                }
            }
            transform:Translate {
                SequentialAnimation on x {
                    running:fog.visible&&fog.running
                    loops:Animation.Infinite
                    NumberAnimation {from:-bank.width*0.15;to:bank.width*0.15;duration:8500+bank.index*3200;easing.type:Easing.InOutSine}
                    NumberAnimation {from:bank.width*0.15;to:-bank.width*0.15;duration:8500+bank.index*3200;easing.type:Easing.InOutSine}
                }
            }
        }
    }
}
