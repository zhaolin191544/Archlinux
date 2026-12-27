pragma Singleton
// The player worth showing, and its synchronised lyrics from lrclib.net.
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    readonly property var player: {
        const all = Mpris.players.values.filter(p => p.trackTitle);
        return all.find(p => p.isPlaying) ?? all.find(p => p.canPause) ?? null;
    }
    readonly property string track: player ? `${player.trackArtist}\n${player.trackTitle}` : ""
    property var lyrics: []
    property real position: 0
    readonly property int line: {
        let found = -1;
        for (let i = 0; i < lyrics.length && lyrics[i].time <= position + 0.2; i++)
            found = i;
        return found;
    }
    readonly property string lyric: lyrics[line]?.text ?? ""

    function clock(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
    }

    onTrackChanged: {
        lyrics = [];
        position = player?.position ?? 0;
        settle.restart();
    }

    // Players publish the title and artist in separate updates.
    Timer {
        id: settle
        interval: 600
        onTriggered: {
            const player = root.player, track = root.track;
            // Browser videos have no artist field that lrclib could match.
            if (!player?.trackArtist || /chrom|brave|firefox/i.test(player.dbusName))
                return;
            const request = new XMLHttpRequest();
            request.onreadystatechange = () => {
                if (request.readyState !== XMLHttpRequest.DONE || request.status !== 200 || track !== root.track)
                    return;
                const lines = [];
                for (const raw of (JSON.parse(request.responseText).syncedLyrics ?? "").split("\n")) {
                    const m = raw.match(/^\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)$/);
                    if (m)
                        lines.push({ time: m[1] * 60 + Number(m[2]), text: m[3] });
                }
                root.lyrics = lines;
            };
            request.open("GET", "https://lrclib.net/api/get?artist_name=" + encodeURIComponent(player.trackArtist)
                + "&track_name=" + encodeURIComponent(player.trackTitle)
                + (player.length > 0 ? "&duration=" + Math.round(player.length) : ""));
            request.send();
        }
    }
    Timer {
        interval: 250
        running: root.player?.isPlaying ?? false
        repeat: true
        triggeredOnStart: true
        onTriggered: root.position = root.player.position
    }
}
