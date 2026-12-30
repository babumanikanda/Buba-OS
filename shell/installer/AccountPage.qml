import QtQuick
import qs.theme
import qs.kit

Page {
    id: page
    readonly property string wrong: Job.user && !/^[a-z][a-z0-9_-]{0,30}$/.test(Job.user) ? "Small letters and numbers only, and a letter first."
        : Job.again && Job.password !== Job.again ? "The two passwords are not the same." : ""
    ready: !!Job.user && !!Job.password && Job.password === Job.again && !wrong
    intro: "You need this name and password to log in, and the password to install programs. Nobody can bring it back if you forget it."
    Component.onCompleted: (Job.user ? first : name).input.forceActiveFocus()
    component Row_: Column {
        property alias title: head.text
        width: parent.width; spacing: 6
        Txt { id: head; leftPadding: 4; strong: true; font.pixelSize: Theme.small; color: Theme.dim }
    }
    Row_ {
        title: "User name"
        Field { id: name; width: parent.width; icon: "user"; placeholder: "mani"; text: Job.user; input.onTextEdited: { page.problem = ""; Job.user = text; } onAccepted: first.input.forceActiveFocus() }
    }
    Row_ {
        title: "Password"
        Field { id: first; width: parent.width; icon: "lock"; secret: true; placeholder: "Password"; text: Job.password; input.onTextEdited: Job.password = text; onAccepted: second.input.forceActiveFocus() }
        Field { id: second; width: parent.width; icon: "lock"; secret: true; placeholder: "The same password again"; text: Job.again; input.onTextEdited: Job.again = text; onAccepted: page.accepted() }
    }
    Txt { visible: text; width: parent.width; leftPadding: 4; text: page.problem || page.wrong; color: Theme.bad; wrapMode: Text.Wrap }
}
