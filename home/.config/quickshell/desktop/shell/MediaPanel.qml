import QtQuick

Popup {
    id: root
    panelWidth: 320
    rightMargin: 260
    readonly property var player: Media.player
    onPlayerChanged: if (!player && open) dismissed()

    Column {
        width: parent.width
        spacing: 14

        Artwork { width: parent.width; height: width; radius: 14 }
        Column {
            width: parent.width
            spacing: 3
            Label { width: parent.width; text: root.player?.trackTitle ?? ""; font.pixelSize: 17; font.weight: Font.Bold }
            Label { width: parent.width; text: [root.player?.trackArtist, root.player?.trackAlbum].filter(t => t).join(" · "); color: Theme.dim }
        }
        Column {
            width: parent.width
            visible: root.player?.lengthSupported ?? false
            Slider {
                width: parent.width
                live: false
                knob: false
                fill: Theme.text
                value: root.player?.length > 0 ? Media.position / root.player.length : 0
                onMoved: value => {
                    if (!root.player?.canSeek)
                        return;
                    root.player.position = value * root.player.length;
                    Media.position = root.player.position;
                }
            }
            Item {
                width: parent.width
                height: 14
                Label { text: Media.clock(Media.position); font.pixelSize: 11; color: Theme.dim }
                Label { anchors.right: parent.right; text: "-" + Media.clock((root.player?.length ?? 0) - Media.position); font.pixelSize: 11; color: Theme.dim }
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 22
            IconButton { width: 44; height: 44; symbol: "backward_fill"; size: 26; onClicked: root.player?.previous() }
            IconButton { width: 44; height: 44; symbol: root.player?.isPlaying ? "pause_fill" : "play_fill"; size: 34; onClicked: root.player?.togglePlaying() }
            IconButton { width: 44; height: 44; symbol: "forward_fill"; size: 26; onClicked: root.player?.next() }
        }
        Column {
            width: parent.width
            visible: Media.lyrics.length > 0
            spacing: 6
            Repeater {
                model: 3
                Label {
                    required property int index
                    width: parent.width
                    text: Media.lyrics[Media.line + index]?.text || (index ? "" : "♪")
                    font.italic: true
                    font.pixelSize: index ? 13 : 15
                    font.weight: index ? Font.Normal : Font.Bold
                    opacity: [1, 0.55, 0.3][index]
                    wrapMode: Text.Wrap
                    maximumLineCount: index ? 1 : 2
                }
            }
        }
    }
}
