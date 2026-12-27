import QtQuick
import Quickshell.Widgets

ClippingRectangle {
    color: Theme.hover

    Symbol { anchors.centerIn: parent; text: "music_note_2"; size: parent.width * 0.42; color: Theme.dim }
    Image {
        anchors.fill: parent
        source: Media.player?.trackArtUrl ?? ""
        sourceSize: Qt.size(512, 512)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        mipmap: true
    }
}
