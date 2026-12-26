import QtQuick
import qs.theme

Text {
    property bool strong: false
    color: Theme.text
    font { family: Theme.font; pixelSize: Theme.body; weight: strong ? 600 : 400; features: ({ "tnum": 1 }) }
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    textFormat: Text.PlainText
}
