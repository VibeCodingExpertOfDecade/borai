import QtQuick

// Project the skin atlas onto six cuboids. Only repaint when the pose or texture changes.
Canvas {
    id: view
    required property string skinUrl
    required property string capeUrl
    required property bool slim
    property real angle: 24
    readonly property bool ready: skin.status===Image.Ready && skin.width===64 && (skin.height===64 || skin.height===32)
    readonly property bool loading: skin.status===Image.Loading
    readonly property bool capeFailed: cloth.status===Image.Error
    readonly property bool capeReady: cloth.status===Image.Ready
    smooth:false
    Image {
        id:skin;visible:false;asynchronous:true;smooth:false
        source:view.skinUrl
        onStatusChanged:view.requestPaint()
    }
    Image {
        id:cloth;visible:false;asynchronous:true;smooth:false
        source:view.capeUrl
        onStatusChanged:view.requestPaint()
    }
    onReadyChanged:requestPaint()
    onSlimChanged:requestPaint()
    onWidthChanged:requestPaint()
    onHeightChanged:requestPaint()
    onVisibleChanged:if(visible)requestPaint()
    onAngleChanged:requestPaint()
    function turn(target) {
        spin.stop()
        spin.to=target+360*Math.round((angle-target)/360)
        spin.start()
    }
    NumberAnimation {id:spin;target:view;property:"angle";duration:390;easing.type:Easing.InOutCubic}
    MouseArea {
        anchors.fill:parent;enabled:view.ready
        cursorShape:pressed?Qt.ClosedHandCursor:Qt.OpenHandCursor
        property real start:0
        onPressed:mouse=>{spin.stop();start=view.angle-mouse.x*1.3}
        onPositionChanged:mouse=>{if(pressed)view.angle=start+mouse.x*1.3}
        onDoubleClicked:view.turn(24)
    }
    onPaint: {
        const ctx=getContext("2d")
        ctx.reset()
        if (!ready || !visible || width<1 || height<1) return
        const a=angle*Math.PI/180, s=Math.sin(a), c=Math.cos(a), pitch=0.16
        const scale=Math.min(width/24,height/36)
        // Each face uses the atlas coordinates and its projected horizontal / vertical axes.
        function face(img,u,v,w,h,x,y,z,dx,dz,dy,drift,shade,mirror) {
            const ratio=img.width/64
            ctx.save()
            ctx.setTransform(scale*(c*dx+s*dz)/w,scale*pitch*(c*dz-s*dx)/w,scale*s*drift/h,scale*(dy+pitch*c*drift)/h,
                             width/2+scale*(c*x+s*z),height/2+scale*(y-16+pitch*(c*z-s*x)))
            if (mirror) {ctx.translate(w,0);ctx.scale(-1,1)}
            ctx.drawImage(img,u*ratio,v*ratio,w*ratio,h*ratio,0,0,w,h)
            if (shade) {ctx.fillStyle="rgba(0,0,0,"+shade+")";ctx.fillRect(0,0,w,h)}
            ctx.restore()
        }
        function box(cx,top,w,h,d,u,v,extra,mirror,cape) {
            const img=cape?cloth:skin
            const W=w+2*extra,H=h+2*extra,D=d+2*extra
            const x=cx-W/2,y=top-extra,z=(cape?-3:0)+D/2,lean=cape?-3:0
            const edge=mirror?u+d+w:u,other=mirror?u:u+d+w
            if (Math.abs(c)>0.001) {
                const front=c>0
                face(img,front!==cape?u+d:u+2*d+w,v+d,w,h,front?x:x+W,y,front?z:z-D,
                     front?W:-W,0,H,lean,0,mirror)
            }
            if (Math.abs(s)>0.001) {
                const left=s>0
                face(img,left?edge:other,v+d,d,h,left?x:x+W,y,left?z-D:z,0,left?D:-D,H,lean,extra?0:0.19,mirror)
            }
            face(img,u+d,v,w,d,x,y,z-D,W,0,0,D,0,mirror)
        }
        const modern=skin.height===64,arm=slim?3:4
        function part(cx,y,w,h,d,u,v,ou,ov,mirror) {
            box(cx,y,w,h,d,u,v,0,mirror,false)
            if (modern || y===0) box(cx,y,w,h,d,ou,ov,y===0?0.48:0.23,mirror,false)
        }
        function leg(left) {
            const unique=modern && left
            part(left?2:-2,20,4,12,4,unique?16:0,unique?48:16,0,unique?48:32,left&&!modern)
        }
        function sleeve(left) {
            const unique=modern && left
            part((left?1:-1)*(4+arm/2),8,arm,12,4,unique?32:40,unique?48:16,unique?48:40,unique?48:32,left&&!modern)
        }
        function cape() {if(capeReady)box(0,8,10,16,1,0,0,0,false,true)}
        if(c>=0)cape()
        leg(s>0);leg(s<=0)
        sleeve(s>0)
        part(0,8,8,12,4,16,16,16,32,false)
        if(c<0)cape()
        sleeve(s<=0)
        part(0,0,8,8,8,0,0,32,0,false)
    }
}
