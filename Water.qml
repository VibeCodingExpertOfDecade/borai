import QtQuick

// A small surface in front of the static shore. Distances are projected so
// the waves are closer together and flatter towards the horizon.
Canvas {
    id: lake
    required property var banner
    required property real speed
    required property bool running
    property real time: 0
    property var drops: []
    Splash {id:physics}
    readonly property real shore:Math.ceil(banner.shore)
    readonly property real depth:Math.max(0,banner.height-shore)
    readonly property real headroom:Math.ceil(68*banner.unit)
    y:shore-headroom
    width:banner.width
    height:Math.max(0,banner.height-y)
    visible:speed>0 && !!banner.texture && depth>0
    onVisibleChanged:{
        if (visible) requestPaint()
        else drops=[]
    }
    onWidthChanged:requestPaint()
    onHeightChanged:requestPaint()
    Timer {
        interval:33;repeat:true
        running:lake.visible && lake.running
        property double last:0
        onRunningChanged:last=Date.now()
        onTriggered:{
            const now=Date.now()
            lake.time+=Math.min(0.08,(now-last)/1000)*lake.speed
            last=now
            lake.requestPaint()
        }
    }
    function splash(px,py) {
        if (!running || !visible || py<0 || py>=depth || px<0 || px>=width) return
        if (drops.length>=4) drops.shift()
        drops.push(physics.impact(px,py,py/depth,time,banner.unit))
    }
    TapHandler {onTapped:eventPoint=>lake.splash(eventPoint.position.x,eventPoint.position.y-lake.headroom)}
    onPaint: {
        if (!visible || !banner.texture || width<2 || height<2) return
        const c=getContext("2d"), t=time, u=banner.unit
        while(drops.length && t-drops[0].start>physics.lifetime) drops.shift()
        c.reset()
        c.save()
        c.translate(0,-y)
        banner.outline(c)
        c.clip()
        c.translate(0,shore)
        const ratio=banner.texture.width/banner.imageWidth
        const left=-banner.imageX*ratio
        const top=(shore-banner.imageY)*ratio
        // Cap the number of scan lines even on a maximized window.
        const band=Math.max(1,Math.ceil(1/ratio),Math.ceil(lake.depth/190))
        for (let row=0; row<lake.depth; row+=band) {
            const depth=row/lake.depth
            const z=42*Math.log(1+depth*4.5)
            const strength=Math.min(1,depth*8)*(0.35+depth)*u
            const swell=Math.sin(z-t*2.35)
            const chop=Math.sin(z*2.34+t*3.12+0.6*swell)
            const slope=Math.cos(z*0.55-t*1.72)+0.48*chop
            const dx=(2.6*swell+1.25*chop)*strength
            const dy=1.6*slope*strength
            const sy=Math.min(banner.texture.height-band*ratio,top+(row+dy)*ratio)
            // Overscan fades in at the shore so no gap opens at either side.
            const pad=4.5*strength
            c.drawImage(banner.texture,left,sy,width*ratio,band*ratio,
                        dx-pad,row,width+2*pad,band)
            for (const drop of drops)
                physics.refract(c,banner.texture,drop,t-drop.start,row,band,left,ratio,sy,
                                dx-pad,width*ratio/(width+2*pad),width)
        }
        for (const drop of drops) physics.spray(c,drop,t-drop.start)
        // The photograph above the shore is already shaded by Cover.
        c.beginPath()
        c.rect(0,0,width,lake.depth)
        c.clip()
        c.translate(0,-shore)
        banner.shade(c)
        c.restore()
    }
}
