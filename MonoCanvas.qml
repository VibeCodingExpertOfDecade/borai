import QtQuick

// Cache a neutral texture once per view, independent of the window size.
// Works on Qt Quick's software renderer as well as accelerated rendering.
Canvas {
    required property url source
    property var texture: null
    property url loadingSource
    onSourceChanged: {
        if (loadingSource && loadingSource!==source) unloadImage(loadingSource)
        texture=null
        requestPaint()
        refresh()
    }
    function refresh() {
        if (!visible) return
        if (texture) requestPaint()
        else if (source.toString().length && !isImageLoading(source)) {loadingSource=source;loadImage(source)}
    }
    Component.onCompleted: refresh()
    onVisibleChanged: refresh()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onImageLoaded: {
        if (!isImageLoaded(source)) return
        const pixels=getContext("2d").createImageData(source.toString())
        const data=pixels.data
        const length=data.length
        for(let i=0;i<length;i+=4) {
            const light=(54*data[i]+183*data[i+1]+19*data[i+2]+128)>>8
            data[i]=light
            data[i+1]=light
            data[i+2]=light
        }
        texture=pixels
        unloadImage(source)
        requestPaint()
    }
}
