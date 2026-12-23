import QtQuick

// Distances are in the plane of the lake. Only depth is foreshortened.
// All random values are sampled once at impact, never while painting.
QtObject {
    readonly property real gravity:515
    readonly property real lifetime:2.35

    function impact(x,y,depth,time,unit) {
        const size=unit*(0.62+0.58*depth)*(0.91+0.18*Math.random())
        const particles=[]
        const phase=Math.random()*6.283
        for(let i=0;i<32;i++) {
            const jet=i>=26
            const angle=phase+2.4*i+0.33*Math.random()
            const speed=jet?5+Math.random()*17:35+Math.random()*90
            const vy=jet?143+Math.random()*80:58+Math.random()*131
            particles.push({vx:speed*Math.cos(angle),vz:speed*Math.sin(angle),vy:vy,
                delay:(jet?0.12:0)+0.055*Math.random(),life:2*vy/gravity,
                radius:0.43+0.89*Math.random(),shine:0.54+0.44*Math.random()})
        }
        return {x:x,y:y,start:time,size:size,p:0.14+depth*0.23,phase:phase,particles:particles}
    }

    // Sample both slopes of the advancing wave from the undisturbed scan line.
    // Narrow strips on each side bend the real reflection without a full-frame filter.
    function refract(c,texture,d,age,row,band,origin,ratio,sy,sx,scale,limit) {
        if (age<=0 || age>lifetime) return
        const radius=d.size*(113*age/(1+0.43*age))
        const dy=(row-d.y)/d.p
        const thickness=d.size*(6+age*2.2)
        if (Math.abs(dy)>radius+thickness) return
        const fade=Math.min(1,age*14)*Math.pow(1-age/lifetime,1.6)
        const outer=Math.sqrt(Math.max(0,(radius+thickness)**2-dy*dy))
        const inner=Math.sqrt(Math.max(0,Math.max(0,radius-2.7*thickness)**2-dy*dy))
        const step=(outer-inner)/5
        if(step<0.15) return
        const wobble=Math.sin(d.phase+0.4*row+age*3)
        for(let side=-1;side<=1;side+=2) {
            for(let k=0;k<5;k++) {
                const mid=inner+(k+0.5)*step
                const q=(radius-Math.sqrt(mid*mid+dy*dy))/thickness+0.10*wobble
                const edge=Math.min(1,Math.max(0,(q+1)*1.6))
                const slope=Math.cos(4.4*q)*Math.exp(-0.49*q*q)*fade*edge
                if(Math.abs(slope)<0.035) continue
                const x=Math.max(0,d.x+side*mid-step/2)
                const w=Math.min(limit,d.x+side*mid+step/2)-x
                if(w<1 || w*scale<1) continue
                const offset=d.size*slope*(1.9+0.6*wobble)
                const srcX=Math.max(0,Math.min(texture.width-w*scale,(x-sx+side*offset*2.5)*scale+origin))
                const srcY=Math.max(0,Math.min(texture.height-band*ratio,sy+offset*ratio*(1+dy/(radius+1))))
                c.drawImage(texture,srcX,srcY,w*scale,band*ratio,x,row,w,band)
                c.fillStyle=slope>0?"white":"#080808"
                c.globalAlpha=Math.abs(slope)*(slope>0?0.18:0.35)
                c.fillRect(x,row,w,band)
                c.globalAlpha=1
            }
        }
    }

    // Each droplet creates a pair of receding wavelets on landing.
    function landing(c,x,y,age,d,brightness) {
        if(age>0.38 || y<0) return
        const radius=d.size*(1+age*27)
        c.lineWidth=0.76*d.size
        c.strokeStyle="white"
        c.globalAlpha=0.56*brightness*(1-age/0.38)**2
        for(let side=-1;side<=1;side+=2) {
            c.beginPath()
            c.moveTo(x-radius*0.85,y)
            c.quadraticCurveTo(x,y+side*radius*d.p*1.65,x+radius*0.85,y)
            c.stroke()
        }
    }

    function spray(c,d,age) {
        if (age<0 || age>1.5) return
        c.save()
        c.translate(d.x,d.y)
        c.scale(d.size,d.size)
        // The rim rises from the cavity, then collapses into a slender central jet.
        if (age<0.34) {
            const f=age/0.34, r=3+f*22, lift=13*Math.sin(Math.PI*f)*(1-f)
            c.lineWidth=0.95
            for(let i=0;i<22;i++) {
                const a=i*2.4+d.phase, rim=r*(1+0.12*Math.sin(5*a))
                const x=Math.cos(a)*rim, y=Math.sin(a)*rim*d.p
                const tip=lift*(0.44+0.78*Math.abs(Math.sin(i*12.3+d.phase)))
                c.beginPath()
                c.moveTo(x*0.56,y*0.58)
                c.quadraticCurveTo(x*0.8,y-tip*0.23,x,y-tip)
                c.quadraticCurveTo(x*0.91,y-tip*0.39,x*0.39,y*0.4)
                c.globalAlpha=(1-f)*0.45
                c.fillStyle="#999999";c.fill()
                c.globalAlpha=(1-f)*0.63
                c.strokeStyle="white";c.stroke()
            }
        }
        if(age>0.09 && age<0.56) {
            const f=(age-0.09)/0.47, h=26*Math.sin(Math.PI*f)*(1-f)
            const x=2*Math.sin(d.phase)*f
            c.beginPath()
            c.moveTo(-6,0)
            c.quadraticCurveTo(-1,-2,x-0.75,-h)
            c.lineTo(x+0.75,-h)
            c.quadraticCurveTo(1,-2,6,0)
            c.fillStyle="#efefef";c.globalAlpha=0.75*(1-f);c.fill()
        }
        c.restore()
        c.lineCap="round"
        for (const b of d.particles) {
            const t=age-b.delay
            if (t<=0 || t>b.life+0.38) continue
            const travel=Math.min(t,b.life)*d.size
            const x=d.x+b.vx*travel, y=d.y+b.vz*d.p*travel
            if (t>=b.life) {
                landing(c,x,y,t-b.life,d,b.shine)
                continue
            }
            const h=d.size*t*(b.vy-0.5*gravity*t)
            const vx=b.vx*d.size, vy=(b.vz*d.p-b.vy+gravity*t)*d.size
            const r=b.radius*d.size
            // Foreshortened, broken reflection on the moving surface.
            if (y+h>0) {
                c.fillStyle="white"
                c.globalAlpha=0.24*b.shine
                c.fillRect(x-r+Math.sin(34*t+b.vz),y+h,3.8*r,0.8*r)
            }
            c.beginPath()
            c.moveTo(x-vx*0.009,y-h-vy*0.009)
            c.lineTo(x,y-h)
            c.strokeStyle="#121212";c.lineWidth=2.1*r;c.globalAlpha=0.46;c.stroke()
            c.strokeStyle="white";c.lineWidth=1.36*r;c.globalAlpha=b.shine;c.stroke()
        }
        c.globalAlpha=1
    }
}
