import QtQuick
import qs.theme
import qs.kit

// One question. `ready` lets the window go on, accepted() is Enter in the last field.
Column {
    property bool ready: true
    property string problem
    property string intro
    signal accepted()
    spacing: 18; topPadding: 4
    Txt { visible: text; width: parent.width; leftPadding: 4; text: parent.intro; color: Theme.dim; wrapMode: Text.Wrap; lineHeight: 1.25 }
}
