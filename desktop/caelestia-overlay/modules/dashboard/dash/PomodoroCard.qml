pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

StyledRect {
    id: root

    readonly property color accent: Pomodoro.isBreak ? Colours.forOutput(Screen.name).palette.m3tertiary : Colours.forOutput(Screen.name).palette.m3primary

    implicitHeight: row.implicitHeight + 2 * Tokens.padding.medium
    radius: Tokens.rounding.extraLarge
    color: Colours.forOutput(Screen.name).tPalette.m3surfaceContainer

    RowLayout {
        id: row

        anchors.fill: parent
        anchors.margins: Tokens.padding.medium
        anchors.leftMargin: Tokens.padding.large
        anchors.rightMargin: Tokens.padding.large
        spacing: Tokens.spacing.medium

        MaterialIcon {
            text: Pomodoro.isBreak ? "coffee" : "timer"
            fontStyle: Tokens.font.icon.medium
            color: root.accent
        }

        ColumnLayout {
            spacing: Tokens.spacing.extraSmall

            StyledText {
                text: "Pomodoro"
                font: Tokens.font.title.small
            }

            StyledText {
                text: Pomodoro.isBreak ? "Descanso · 5 min" : "Estudio · 25 min"
                color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
            }
        }

        StyledText {
            Layout.minimumWidth: 105
            text: Pomodoro.display
            horizontalAlignment: Text.AlignHCenter
            font: Tokens.font.clock.size(23).weight(Font.DemiBold).build()
            color: root.accent
        }

        StyledProgressBar {
            Layout.fillWidth: true
            Layout.minimumWidth: 30
            value: Pomodoro.progress
            fgColour: root.accent
        }

        TextButton {
            text: Pomodoro.isBreak ? "Ir a estudio" : "Ir a descanso"
            type: TextButton.Tonal
            disabled: Pomodoro.running
            onClicked: Pomodoro.changePhase()
        }

        IconButton {
            icon: "restart_alt"
            type: IconButton.Text
            Accessible.name: "Reiniciar Pomodoro"
            onClicked: Pomodoro.reset()
        }

        IconTextButton {
            icon: Pomodoro.running ? "pause" : "play_arrow"
            text: Pomodoro.running ? "Pausar" : "Iniciar"
            onClicked: Pomodoro.toggle()
        }
    }
}
