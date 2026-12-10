pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

StyledRect {
    id: root

    implicitWidth: 840
    implicitHeight: 420
    radius: Tokens.rounding.extraLarge
    color: Colours.forOutput(Screen.name).tPalette.m3surfaceContainer

    function frequency(habit: var): string {
        if (habit.paused)
            return "En pausa";
        if (habit.frequency === "weekly")
            return habit.target ? qsTr("%1 por semana").arg(habit.target) : "Semanal";
        if (habit.frequency === "monthly")
            return habit.target ? qsTr("%1 al mes").arg(habit.target) : "Mensual";
        return "Diario";
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

        RowLayout {
            Layout.fillWidth: true

            StyledText {
                Layout.fillWidth: true
                text: "Hábitos de LifeOS"
                font: Tokens.font.title.medium
            }

            IconButton {
                icon: "open_in_new"
                type: IconButton.Text
                Accessible.name: "Abrir Hábitos en LifeOS"
                onClicked: LifeOs.open("habits")
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: !LifeOs.loaded || LifeOs.zenError || LifeOs.habits.length === 0
            text: !LifeOs.loaded ? "Cargando hábitos…" : LifeOs.zenError
                ? "No se pudieron leer los hábitos de Zen." : "Aún no hay hábitos."
            color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
        }

        ListView {
            id: habitsView

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Tokens.spacing.small
            model: LifeOs.habits
            ScrollBar.vertical: ScrollBar {}

            delegate: StyledRect {
                id: card

                required property var modelData

                width: habitsView.width - Tokens.padding.large
                height: row.implicitHeight + Tokens.padding.medium * 2
                radius: Tokens.rounding.medium
                color: Colours.forOutput(Screen.name).tPalette.m3surfaceContainerHigh

                RowLayout {
                    id: row

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.medium
                    spacing: Tokens.spacing.medium

                    StyledText {
                        text: card.modelData.emoji || "◎"
                        font: Tokens.font.title.small
                        color: Colours.forOutput(Screen.name).palette.m3primary
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.extraSmall

                        StyledText {
                            Layout.fillWidth: true
                            text: card.modelData.name
                            font: Tokens.font.body.medium
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: card.modelData.category || ""
                            visible: text.length > 0
                            elide: Text.ElideRight
                            color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
                        }
                    }

                    StyledText {
                        text: root.frequency(card.modelData)
                        color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
                    }

                    MaterialIcon {
                        text: card.modelData.done ? "check_circle" : "radio_button_unchecked"
                        fontStyle: Tokens.font.icon.small
                        color: card.modelData.done ? Colours.forOutput(Screen.name).palette.m3primary : Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
                        Accessible.name: card.modelData.done ? "Registrado hoy" : "Sin registro hoy"
                    }
                }
            }
        }
    }
}
