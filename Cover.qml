import QtQuick

// The two lower shoulders meet the circular play recess with a horizontal tangent.
MonoCanvas {
    id: art
    required property real unit
    property bool recess:true
    property bool sidePanel:false
    property real corner:28*unit
    onCornerChanged:requestPaint()
    source: Qt.resolvedUrl("art/alpine.png")
    readonly property real aspect:texture?texture.width/texture.height:1860/846
    readonly property real imageWidth:Math.max(width,height*aspect)
    readonly property real imageHeight:imageWidth/aspect
    // Pixel landmarks in the alpine panorama. The sky and water use this
    // same crop, even in the tall sign-in panel or the small menu preview.
    readonly property real imageX:Math.max(width-imageWidth,Math.min(0,width*(sidePanel?0.59:0.72)-imageWidth*1345/1860))
    readonly property real imageY:(height-imageHeight)*0.42
    readonly property real moonX:imageX+imageWidth*1345/1860
    readonly property real moonY:imageY+imageHeight*194/846
    readonly property real shore:imageY+imageHeight*506/846
    function outline(c) {
        const u=unit,r=corner,mid=width/2,bottom=sidePanel?height:height-1
        c.beginPath()
        if (sidePanel) {
            c.roundedRect(-r,0,width+r,height,r,r)
            return
        }
        c.moveTo(r,1)
        c.lineTo(width-r,1)
        c.quadraticCurveTo(width-1,1,width-1,r)
        c.lineTo(width-1,height-r)
        c.quadraticCurveTo(width-1,bottom,width-r,bottom)
        if (recess) {
            c.lineTo(mid+82*u,bottom)
            c.bezierCurveTo(mid+47*u,bottom,mid+61*u,bottom-53*u,mid,bottom-53*u)
            c.bezierCurveTo(mid-61*u,bottom-53*u,mid-47*u,bottom,mid-82*u,bottom)
        }
        c.lineTo(r,bottom)
        c.quadraticCurveTo(1,bottom,1,height-r)
        c.lineTo(1,r)
        c.quadraticCurveTo(1,1,r,1)
        c.closePath()
    }
    function shade(c) {
        const shade=c.createLinearGradient(0,0,0,height)
        shade.addColorStop(0,"#26000000")
        shade.addColorStop(0.18,"#00000000")
        shade.addColorStop(0.62,"#00000000")
        shade.addColorStop(1,recess?"#a6000000":"#38000000")
        c.fillStyle=shade
        c.fillRect(0,0,width,height)
        if (recess) {
            const ink=c.createRadialGradient(0,height,0,0,height,Math.min(width*0.68,410*unit))
            ink.addColorStop(0,"#96000000")
            ink.addColorStop(1,"#00000000")
            c.fillStyle=ink
            c.fillRect(0,0,width,height)
        }
    }
    onPaint: {
        if (!visible || !texture || width<1 || height<1) return
        const c=getContext("2d")
        c.reset()
        outline(c)
        c.save()
        c.clip()
        c.drawImage(texture,imageX,imageY,imageWidth,imageHeight)
        shade(c)
        c.restore()
    }
}
