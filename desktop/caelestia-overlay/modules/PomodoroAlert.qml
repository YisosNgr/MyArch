pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.services

PanelWindow {
    id: root

    property bool finishedBreak

    visible: false
    color: "transparent"
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight
    mask: Region {}

    WlrLayershell.namespace: "caelestia-pomodoro-alert"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    contentItem.Tokens.screen: screen?.name ?? ""

    Connections {
        target: Pomodoro

        function onPhaseFinished(finishedBreak: bool): void {
            const monitor = ShellState.forActive()?.modelData ?? Screens.screens[0];
            if (!monitor)
                return;
            if (root.screen !== monitor) {
                root.visible = false;
                root.screen = monitor;
            }
            root.finishedBreak = finishedBreak;
            root.visible = true;
            hideTimer.restart();
        }
    }

    Timer {
        id: hideTimer

        interval: 5000
        onTriggered: root.visible = false
    }

    StyledRect {
        id: card

        readonly property color accent: root.finishedBreak ? Colours.forOutput(Screen.name).palette.m3primary : Colours.forOutput(Screen.name).palette.m3tertiary

        anchors.fill: parent
        implicitWidth: Math.max(240, row.implicitWidth + 2 * Tokens.padding.extraLarge)
        implicitHeight: row.implicitHeight + 2 * Tokens.padding.large
        radius: Tokens.rounding.extraLarge
        color: Colours.forOutput(Screen.name).palette.m3surfaceContainerHigh
        border.width: 1
        border.color: Qt.alpha(accent, 0.6)

        RowLayout {
            id: row

            anchors.centerIn: parent
            spacing: Tokens.spacing.medium

            MaterialIcon {
                text: root.finishedBreak ? "play_arrow" : "coffee"
                fontStyle: Tokens.font.icon.medium
                color: card.accent
            }

            StyledText {
                text: root.finishedBreak ? "Es hora de Seguir trabajando!!!" : "Descanso"
                font: Tokens.font.title.medium
            }
        }
    }
}
