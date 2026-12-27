import QtQuick

Popup {
    id: root
    panelWidth: 232
    leftMargin: 10

    function run(command: var): void {
        dismissed();
        Niri.spawn(command);
    }

    Column {
        x: -8
        width: parent.width + 16
        spacing: 2

        MenuRow { width: parent.width; symbol: "desktopcomputer"; text: "关于本机"; onClicked: root.run(["missioncenter"]) }
        MenuRow { width: parent.width; symbol: "gear_alt"; text: "系统设置…"; onClicked: root.run(["env", "XDG_CURRENT_DESKTOP=GNOME", "gnome-control-center"]) }
        Rectangle { width: parent.width; height: 1; color: Theme.line }
        MenuRow { width: parent.width; symbol: "moon"; text: "睡眠"; onClicked: root.run(["systemctl", "suspend"]) }
        ConfirmRow { label: "重新启动"; symbol: "arrow_clockwise"; command: ["systemctl", "reboot"] }
        ConfirmRow { label: "关机"; symbol: "power"; command: ["systemctl", "poweroff"] }
        Rectangle { width: parent.width; height: 1; color: Theme.line }
        ConfirmRow { label: "退出登录"; symbol: "square_arrow_right"; command: ["niri", "msg", "action", "quit", "--skip-confirmation"] }
    }

    // Ends the session, so it takes a second click.
    component ConfirmRow: MenuRow {
        id: row
        property string label
        property var command
        property bool armed: false
        width: parent.width
        text: armed ? `再点一次${label}` : `${label}…`
        onClicked: armed ? root.run(command) : armed = true
        Connections {
            target: root
            function onOpenChanged() { row.armed = false; }
        }
    }
}
