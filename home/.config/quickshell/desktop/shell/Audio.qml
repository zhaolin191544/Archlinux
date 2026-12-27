pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink?.ready ?? false
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property string symbol: muted || volume <= 0 ? "speaker_slash_fill"
        : volume < 0.34 ? "speaker_1_fill" : volume < 0.67 ? "speaker_2_fill" : "speaker_3_fill"

    function set(value: real): void {
        if (!ready)
            return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1, value));
    }
    function toggleMute(): void {
        if (ready)
            sink.audio.muted = !sink.audio.muted;
    }

    PwObjectTracker { objects: [root.sink] }
}
