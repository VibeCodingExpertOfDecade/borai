import QtQuick
import QtQuick.Controls as QQ
import Quickshell.Io

Item {
    id:panel
    required property var launcher
    readonly property bool en:launcher.english
    property string status:"loading"
    property bool following:true
    property bool problemsOnly:false
    property var history:[]
    property int serial:0
    readonly property string query:search.text.trim().toLowerCase()
    readonly property int count:lines.count
    readonly property int capacity:800

    Process {
        id:reader
        command:["python3","-u",
                 decodeURIComponent(Qt.resolvedUrl("../backend/logtail.py").toString().slice(7)),launcher.game]
        running:true
        stdout:SplitParser {
            onRead:data=>{
                try {panel.receive(JSON.parse(data))}
                catch(e) {panel.status="error"}
            }
        }
        onExited:(code,status)=>{if(code!==0) panel.status="error"}
    }
    ListModel {id:lines}
    function include(row) {
        return (!problemsOnly || row.problem) && (!query || row.message.toLowerCase().includes(query))
    }
    function receive(event) {
        if (event.reset) {
            history=[]
            serial=0
            lines.clear()
        }
        status=event.state
        for (const message of event.lines) {
            const row={number:++serial,message:message,problem:/\b(WARN|WARNING|ERROR|FATAL)\b|Exception|Caused by:/i.test(message)}
            history.push(row)
            if (include(row)) lines.append(row)
        }
        if(history.length>capacity) history.splice(0,history.length-capacity)
        while(lines.count && lines.get(0).number<=serial-capacity) lines.remove(0)
        if(following) Qt.callLater(scrollDown)
    }
    function scrollDown() {
        if (following && lines.count) view.positionViewAtEnd()
    }
    function filterRows() {
        lines.clear()
        for (const row of history) if (include(row)) lines.append(row)
        if (following) Qt.callLater(scrollDown)
    }
    onQueryChanged:filterRows()
    onProblemsOnlyChanged:filterRows()
    onFollowingChanged:if(following) Qt.callLater(scrollDown)
    function copyVisible() {
        const selected=[]
        for(let i=0;i<lines.count;i++) selected.push(lines.get(i).message)
        clipboard.text=selected.join("\n")
        clipboard.selectAll()
        clipboard.copy()
        clipboard.text=""
        copied.restart()
    }
    TextEdit {id:clipboard;visible:false;readOnly:true;textFormat:TextEdit.PlainText}
    Timer {id:copied;interval:1400}
    Label {text:panel.en?"Live logs":"Logi na żywo";font.pixelSize:30;font.weight:Font.Bold}
    Row {
        id:tools;anchors.right:parent.right;spacing:8
        Action {
            iconName:panel.following?"pause":"play_arrow"
            text:panel.following?(panel.en?"Pause":"Pauza"):(panel.en?"Follow":"Śledź")
            tip:panel.en?"Toggle auto-scroll":"Włącz lub wyłącz przewijanie"
            size:14;brand:!panel.following;onClicked:panel.following=!panel.following
        }
        Action {
            iconName:copied.running?"check":"content_copy"
            tip:panel.en?"Copy filtered log":"Kopiuj widoczne wpisy";enabled:lines.count>0
            onClicked:panel.copyVisible()
        }
        Action {
            iconName:"folder_open";tip:panel.en?"Open logs folder":"Otwórz folder logów"
            enabled:panel.status==="ready" && !!launcher.folderUrl
            onClicked:Qt.openUrlExternally(launcher.folderUrl+"/logs")
        }
    }
    Label {
        y:44;width:parent.width
        text:launcher.picked.title+"   ·   "+launcher.version+"   /   logs/latest.log"
        font.pixelSize:13;color:"#adadad"
    }
    SearchBox {
        id:search;y:83;width:filter.x-12;english:panel.en
        placeholderText:panel.en?"Search logs":"Szukaj w logach"
    }
    Action {
        id:filter;y:84;anchors.right:parent.right;size:13
        text:panel.en?"Warnings and errors":"Ostrzeżenia i błędy"
        iconName:panel.problemsOnly?"check":"filter_list";brand:panel.problemsOnly
        onClicked:panel.problemsOnly=!panel.problemsOnly
    }
    Rectangle {
        id:consoleBox
        y:141;width:parent.width;height:parent.height-y-36
        color:"#161616";radius:17
        ListView {
            id:view
            anchors.fill:parent;anchors.margins:12;clip:true
            model:lines;boundsBehavior:Flickable.StopAtBounds
            onMovementStarted:if(!atYEnd||verticalVelocity<0) panel.following=false
            onContentYChanged:if(moving && !atYEnd) panel.following=false
            QQ.ScrollBar.vertical:QQ.ScrollBar {onPressedChanged:if(pressed) panel.following=false}
            delegate:Rectangle {
                id:entry
                required property int number
                required property string message
                required property bool problem
                width:view.width-10;height:Math.max(25,body.implicitHeight+8)
                color:problem?"#282828":"transparent";radius:6
                Label {
                    x:2;y:4;width:43;horizontalAlignment:Text.AlignRight
                    font.family:"monospace";font.pixelSize:12;color:"#858585";text:entry.number
                }
                TextEdit {
                    id:body
                    x:56;y:4;width:parent.width-x-5
                    text:entry.message;font.family:"monospace";font.pixelSize:13
                    color:entry.problem?"white":"#cccccc";font.bold:entry.problem
                    readOnly:true;selectByMouse:true;textFormat:TextEdit.PlainText
                    wrapMode:TextEdit.WrapAtWordBoundaryOrAnywhere
                }
            }
        }
        Label {
            visible:!lines.count;anchors.centerIn:parent;font.pixelSize:14;color:"#bcbcbc"
            text:panel.status==="error"?(panel.en?"Cannot read latest.log":"Nie można odczytać latest.log"):
                 panel.history.length?(panel.en?"No matching lines":"Brak pasujących wpisów"):
                 panel.en?"Waiting for Minecraft to write logs…":"Czekam na pierwsze wpisy Minecrafta…"
        }
    }
    Row {
        spacing:9;anchors.bottom:parent.bottom;height:26
        Rectangle {width:7;height:7;radius:4;anchors.verticalCenter:parent.verticalCenter;color:panel.status==="ready"&&panel.following?"white":"#777777"}
        Label {
            anchors.verticalCenter:parent.verticalCenter;font.pixelSize:12;color:"#bcbcbc"
            text:panel.status==="error"?(panel.en?"Read error":"Błąd odczytu"):
                 panel.status!=="ready"?(panel.en?"Waiting for file":"Oczekiwanie na plik"):
                 panel.following?(panel.en?"Auto-scroll":"Autoprzewijanie"):(panel.en?"Scroll paused":"Przewijanie wstrzymane")
        }
    }
    Label {
        anchors.right:parent.right;anchors.bottom:parent.bottom;height:26;font.pixelSize:12;color:"#acacac"
        text:(panel.en?"Lines shown  ":"Widoczne wpisy  ")+lines.count+" / "+Math.min(panel.serial,panel.capacity)
    }
}
