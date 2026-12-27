// A monochrome symbol, named by its ligature, for example "wifi".
import QtQuick

Text {
    property int size: 16

    font.family: Theme.symbols
    font.pixelSize: size
    font.features: { "liga": 1 }
    color: Theme.text
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    textFormat: Text.PlainText
}
