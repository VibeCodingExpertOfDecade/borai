import QtQuick

// Reuse the game's articulated flight atlas. Only the narrow sky band needs repainting.
Item {
    id:sky
    required property bool playing
    required property bool mist
    property real time:0
    required property var banner
    readonly property real diameter:Math.min(banner.imageHeight*0.32,width*0.48,banner.moonY*2)
    Image {
        visible:sky.mist && sky.diameter>0
        width:Math.max(0,sky.diameter);height:width
        x:sky.banner.moonX-width/2;y:sky.banner.moonY-height/2
        source:"art/lake/halo.png"
        opacity:0.10+0.05*Math.cos(sky.time*0.43)
    }
    Timer {
        interval:33;repeat:true;running:sky.playing && sky.visible
        property double last:0
        onRunningChanged:last=Date.now()
        onTriggered:{
            const now=Date.now()
            sky.time+=Math.max(0,Math.min(0.08,(now-last)/1000))
            last=now
            flock.requestPaint()
        }
    }
    function wingFrame(i,t) {
        const beats=3+(i*7)%4
        const phase=(t*(2.34+0.16*((i*3)%5))+i*2.39+0.1*Math.sin(t*1.21+i))%(beats+3.1+0.44*(i%3))
        const cycle=Math.floor(phase)
        if (cycle>=beats) return 0
        return (cycle===0?0:cycle===beats-1?64:32)+Math.floor(32*(phase-cycle))
    }
    Canvas {
        id:flock
        width:parent.width;height:parent.height*0.4
        readonly property url atlas:Qt.resolvedUrl("art/lake/flock.png")
        // Flight delay, altitude, wingspan and viewing angle.
        readonly property var birds:[[0,0,34,1],[0.58,-16,28,2],[0.97,12,35,0],[1.64,-5,27,1],[2.16,-21,25,2],
                                     [0,0,15,2],[0.70,8,17,1],[1.48,-4,14,2],[1.89,10,16,1]]
        Component.onCompleted:loadImage(atlas)
        onImageLoaded:requestPaint()
        onVisibleChanged:if (visible) requestPaint()
        onWidthChanged:requestPaint()
        onHeightChanged:requestPaint()
        onPaint:{
            if (!visible || !isImageLoaded(atlas) || width<1 || height<1) return
            const c=getContext("2d"), t=sky.time, u=Math.min(sky.height/348,width/540)
            c.reset()
            for(let i=birds.length-1;i>=0;i--) {
                const b=birds[i], far=i>=5
                const track=((t+(far?21:7.74)-b[0])%(far?24.3:18.8))/(far?16.8:11.2)
                if (track>1) continue
                const distance=far?0.94+0.24*track:1.28-0.36*track
                const p=track*(far?1.18:0.92)/distance
                const x=width*(1.14*p-0.07), size=b[2]*0.79*u/distance
                const bend=p*6.283+0.21*Math.sin(t*0.59+i)
                const y=Math.max(sky.height*0.17,sky.banner.moonY)+u*((far?-19:6)+b[1]-14*Math.sin(bend)+3*Math.sin(t*0.91+i*1.72))
                const index=96*b[3]+sky.wingFrame(i,t)
                c.save()
                c.translate(x,y)
                c.rotate(0.16*Math.sin(bend+0.65)+0.08*Math.sin(t+i*3.2))
                c.globalAlpha=(far?0.48:0.87)*Math.max(0,Math.min(1,x/size,(width-x)/size))
                c.drawImage(atlas,(index%16)*80,Math.floor(index/16)*80,80,80,-size/2,-size/2,size,size)
                c.restore()
            }
        }
    }
}
