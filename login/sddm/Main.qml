import QtQuick
import QtQuick.Effects

// SDDM login screen. `sddm`, `config`, `userModel` and `sessionModel` come from SDDM.
Rectangle {
    id: root
    width: 1600; height: 900
    color: "#0c0a14"
    property int session: Math.max(0, sessionModel.lastIndex)
    property int userIndex: Math.max(0, userModel.lastIndex)
    property string message: ""
    readonly property color text: "#f6f6f8"
    readonly property color dim: Qt.rgba(1, 1, 1, .72)
    // UserRole numbers of SDDM's models: name 257, real name 258; session name 260
    readonly property string login: value(userModel, userIndex, 257)
    readonly property string person: value(userModel, userIndex, 258) || login
    function value(m, row, role) { return m.data(m.index(row, 0), role) ?? ""; }
    function submit() { message = ""; sddm.login(login, password.text, session); }

    Connections {
        target: sddm
        function onLoginFailed() { root.message = "Wrong password"; password.text = ""; password.forceActiveFocus(); }
    }

    Image { id: wall; anchors.fill: parent; source: config.background; fillMode: Image.PreserveAspectCrop; visible: false }
    MultiEffect { anchors.fill: wall; source: wall; blurEnabled: true; blur: 1; blurMax: 48; brightness: -.12; saturation: .25; autoPaddingEnabled: false }

    component Glass: Rectangle {
        color: "#c7110e18"
        border { width: 1; color: Qt.rgba(1, 1, 1, .14) }
    }
    component Label: Text { color: root.text; font { family: "Inter"; pixelSize: 13 } }
    component Press: Glass {
        id: press
        property alias label: t.text
        signal clicked()
        height: 40; width: t.implicitWidth + 34; radius: 20
        color: m.containsMouse ? "#dd2a2634" : "#c7110e18"
        activeFocusOnTab: true
        border { width: activeFocus ? 2 : 1; color: activeFocus ? "#ccffffff" : "#24ffffff" }
        Keys.onReturnPressed: clicked()
        Keys.onSpacePressed: clicked()
        Accessible.role: Accessible.Button
        Accessible.name: label
        Label { id: t; anchors.centerIn: parent }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: press.clicked() }
    }

    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: clock.now = new Date() }
    Column {
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: -150 }
        Label { id: clock; property date now: new Date(); text: Qt.formatTime(now, config.hour24 === "true" ? "HH:mm" : "h:mm AP").replace(/ [AP]M$/i, ""); font { pixelSize: 104; weight: 600 } anchors.horizontalCenter: parent.horizontalCenter }
        Label { text: Qt.formatDate(clock.now, "dddd, d MMMM"); color: root.dim; font.pixelSize: 19; anchors.horizontalCenter: parent.horizontalCenter }
    }

    Column {
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: 70 }
        spacing: 14
        Press {
            label: root.person
            anchors.horizontalCenter: parent.horizontalCenter
            onClicked: { root.userIndex = (root.userIndex + 1) % userModel.count; password.forceActiveFocus(); }
        }
        Glass {
            width: 320; height: 46; radius: 23
            border { width: password.activeFocus ? 1.5 : 1; color: password.activeFocus ? "#99ffffff" : "#24ffffff" }
            TextInput {
                id: password
                anchors { fill: parent; leftMargin: 22; rightMargin: 22 }
                verticalAlignment: TextInput.AlignVCenter; horizontalAlignment: TextInput.AlignHCenter
                echoMode: TextInput.Password; color: root.text; focus: true; clip: true
                font { family: "Inter"; pixelSize: 15 }
                onAccepted: root.submit()
                Accessible.name: "Password"
                Label { visible: !password.text; anchors.centerIn: parent; text: "Password"; color: root.dim }
            }
        }
        Label { text: root.message || (keyboard.capsLock ? "Caps Lock is on" : " "); color: root.message ? "#f87171" : root.dim; anchors.horizontalCenter: parent.horizontalCenter }
    }

    Press {
        anchors { left: parent.left; bottom: parent.bottom; margins: 24 }
        visible: label !== ""
        label: root.value(sessionModel, root.session, 260)
        onClicked: root.session = (root.session + 1) % sessionModel.rowCount()
    }
    Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 34 } text: config.name; color: root.dim; font.weight: 600 }
    Row {
        anchors { right: parent.right; bottom: parent.bottom; margins: 24 }
        spacing: 8
        Press { visible: sddm.canSuspend; label: "Sleep"; onClicked: sddm.suspend() }
        Press { visible: sddm.canReboot; label: "Restart"; onClicked: sddm.reboot() }
        Press { visible: sddm.canPowerOff; label: "Shut down"; onClicked: sddm.powerOff() }
    }
    Component.onCompleted: password.forceActiveFocus()
}
