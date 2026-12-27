//@ pragma IconTheme WhiteSur-dark
// The lock screen. It runs as its own process (desktop-lock.service), so that
// reloading or crashing the desktop cannot affect it; if it crashes itself, the
// screen stays locked and the service shows it again.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Pam
import Quickshell.Wayland

ShellRoot {
    id: root

    property string password
    property string problem
    signal failed

    function submit(): void {
        if (pam.active || !password)
            return;
        problem = "";
        pam.start();
    }

    PamContext {
        id: pam
        config: "hyprlock"
        onPamMessage: if (responseRequired) respond(root.password)
        onCompleted: result => {
            root.password = "";
            if (result === PamResult.Success) {
                lock.locked = false;
                Qt.quit();
                return;
            }
            root.problem = result === PamResult.MaxTries ? "尝试次数过多，请稍后再试" : result === PamResult.Error ? "验证服务出错，请再试一次" : "密码不正确";
            root.failed();
        }
    }

    // For trying it out: DESKTOP_LOCK_TEST=20 unlocks by itself after 20 seconds.
    Timer {
        readonly property int seconds: Number(Quickshell.env("DESKTOP_LOCK_TEST") ?? 0)
        running: seconds > 0
        interval: seconds * 1000
        onTriggered: {
            lock.locked = false;
            Qt.quit();
        }
    }

    WlSessionLock {
        id: lock
        locked: true

        WlSessionLockSurface {
            id: surface
            color: "#101012"

            Image {
                id: wallpaper
                anchors.fill: parent
                source: Theme.wallpaper ? `file://${Theme.wallpaper}` : ""
                sourceSize: Qt.size(surface.width, surface.height)
                fillMode: Image.PreserveAspectCrop
                visible: false
            }
            MultiEffect {
                anchors.fill: parent
                source: wallpaper
                autoPaddingEnabled: false
                blurEnabled: true
                blur: 1
                blurMax: 48
                brightness: -0.12
            }
            SystemClock { id: clock; precision: SystemClock.Minutes }

            MouseArea { anchors.fill: parent; onClicked: field.forceActiveFocus() }

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.11
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDateTime(clock.date, "M月d日 ") + "星期" + "日一二三四五六"[clock.date.getDay()]
                    font { pixelSize: 24; weight: Font.Medium }
                    color: "#e6ffffff"
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatTime(clock.date, "HH:mm")
                    font { pixelSize: 132; weight: Font.DemiBold }
                    color: "#f2ffffff"
                }
            }

            Column {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: parent.height * 0.12 }
                spacing: 14

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 72
                    height: 72
                    radius: 36
                    color: "#33ffffff"
                    Symbol { anchors.centerIn: parent; text: "person_fill"; size: 38; color: "#ffffff" }
                }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: Quickshell.env("USER"); font { pixelSize: 16; weight: Font.DemiBold } color: "#ffffff" }
                Rectangle {
                    id: pill
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 230
                    height: 38
                    radius: 19
                    color: "#40ffffff"
                    border { width: 1; color: "#4dffffff" }
                    transform: Translate { id: shift }

                    TextInput {
                        id: field
                        anchors { fill: parent; leftMargin: 18; rightMargin: 38 }
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        passwordCharacter: "●"
                        // Passwords must not reach the input method.
                        inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                        font { family: Theme.font; pixelSize: 13; letterSpacing: 3 }
                        color: "#ffffff"
                        clip: true
                        focus: true
                        enabled: !pam.active
                        onEnabledChanged: if (enabled) forceActiveFocus()
                        Component.onCompleted: forceActiveFocus()
                        text: root.password
                        onTextEdited: { root.password = text; root.problem = ""; }
                        onAccepted: root.submit()
                        Keys.onEscapePressed: root.password = ""
                        Label { visible: !root.password; height: parent.height; text: pam.active ? "正在验证…" : "输入密码"; color: "#b3ffffff" }
                    }
                    IconButton { anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } width: 30; height: 30; visible: root.password !== ""; symbol: "arrow_right_circle"; size: 22; onClicked: root.submit() }
                }
                Label { anchors.horizontalCenter: parent.horizontalCenter; height: 18; text: root.problem; color: "#ffffff" }
            }

            SequentialAnimation {
                id: shake
                loops: 3
                NumberAnimation { target: shift; property: "x"; to: 10; duration: 45 }
                NumberAnimation { target: shift; property: "x"; to: -10; duration: 90 }
                NumberAnimation { target: shift; property: "x"; to: 0; duration: 45 }
            }
            Connections {
                target: root
                function onFailed() { shake.start(); }
            }
        }
    }
}
