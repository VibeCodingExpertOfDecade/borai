import QtQuick

Item {
    id:pulse
    required property bool running
    visible:running
    property real elapsed:0
    // A quick contraction followed by a slower release, then a smaller echo.
    function impulse(start,rise,release) {
        const t=elapsed-start
        if(t<=0 || t>=rise+release)return 0
        return 0.5-0.5*Math.cos(Math.PI*(t<rise?t/rise:1+(t-rise)/release))
    }
    readonly property real beat:running?impulse(0,125,225)+0.62*impulse(330,105,360):0
    SequentialAnimation on elapsed {
        running:pulse.running
        loops:Animation.Infinite
        NumberAnimation {from:0;to:1120;duration:1120}
        PauseAnimation {duration:640}
    }
    // Rasterize the soft edge once. Only the opacity and scale animate.
    Canvas {
        anchors.centerIn:parent;width:Math.ceil(parent.width*1.52);height:width
        opacity:0.11+0.52*pulse.beat;scale:1+0.05*pulse.beat
        onWidthChanged:requestPaint()
        onVisibleChanged:if(visible)requestPaint()
        onPaint:{
            const ctx=getContext("2d"),r=width/2
            ctx.reset()
            const glow=ctx.createRadialGradient(r,r,r*0.60,r,r,r)
            glow.addColorStop(0,"#ecffffff")
            glow.addColorStop(0.31,"#64ffffff")
            glow.addColorStop(0.65,"#13ffffff")
            glow.addColorStop(1,"#00ffffff")
            ctx.fillStyle=glow
            ctx.fillRect(0,0,width,height)
        }
    }
}
