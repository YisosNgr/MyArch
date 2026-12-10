pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

ColumnLayout {
    id: root

    required property date selectedDate
    signal datePicked(date value)

    readonly property string dateKey: Qt.formatDate(selectedDate, "yyyy-MM-dd")
    readonly property var dayAgenda: LifeOs.agendaFor(dateKey)
    readonly property bool todaySelected: dateKey === Qt.formatDate(new Date(), "yyyy-MM-dd")

    spacing: Tokens.spacing.small

    function moveDay(step: int): void {
        const date = selectedDate;
        datePicked(new Date(date.getFullYear(), date.getMonth(), date.getDate() + step));
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        StyledText {
            Layout.fillWidth: true
            text: "Agenda"
            font: Tokens.font.title.medium
        }

        TextButton {
            text: "Hoy"
            type: TextButton.Tonal
            disabled: root.todaySelected
            onClicked: root.datePicked(new Date())
        }

        IconButton {
            icon: "add"
            type: IconButton.Text
            disabled: LifeOs.editingTask
            Accessible.name: "Añadir tarea al día seleccionado"
            onClicked: LifeOs.taskEditorRequested(root.selectedDate)
        }

        IconButton {
            icon: "open_in_new"
            type: IconButton.Text
            Accessible.name: "Abrir Planner en LifeOS"
            onClicked: LifeOs.open("planner")
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.extraSmall

        IconButton {
            icon: "chevron_left"
            type: IconButton.Text
            Accessible.name: "Día anterior"
            onClicked: root.moveDay(-1)
        }

        StyledText {
            Layout.fillWidth: true
            text: Qt.locale("es_ES").toString(root.selectedDate, "ddd d MMM")
            horizontalAlignment: Text.AlignHCenter
            color: Colours.forOutput(Screen.name).palette.m3primary
            font: Tokens.font.title.small
            elide: Text.ElideRight
        }

        IconButton {
            icon: "chevron_right"
            type: IconButton.Text
            Accessible.name: "Día siguiente"
            onClicked: root.moveDay(1)
        }
    }

    StyledText {
        Layout.fillWidth: true
        visible: LifeOs.plannerError
        text: "Sin conexión con Planner."
        color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
        wrapMode: Text.WordWrap
    }

    StyledText {
        Layout.fillWidth: true
        visible: LifeOs.editingTask || LifeOs.taskMessage.length > 0
        text: LifeOs.editingTask ? "Guardando en Planner…" : LifeOs.taskMessage
        color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
        wrapMode: Text.WordWrap
    }

    RowLayout {
        Layout.fillWidth: true
        visible: LifeOs.lastDeletedTask.length > 0 && !LifeOs.editingTask

        StyledText {
            Layout.fillWidth: true
            text: "Tarea borrada"
            color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
        }

        TextButton {
            text: "Deshacer"
            type: TextButton.Text
            onClicked: LifeOs.editTask("restore-task", [LifeOs.lastDeletedTask])
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        ListView {
            id: agendaList

            anchors.fill: parent
            visible: count > 0
            clip: true
            spacing: Tokens.spacing.extraSmall
            model: root.dayAgenda
            ScrollBar.vertical: ScrollBar {}

            delegate: StyledRect {
                id: entry

                required property var modelData

                width: agendaList.width - Tokens.padding.small
                height: taskRow.implicitHeight + 2 * Tokens.padding.small
                radius: Tokens.rounding.medium
                color: Colours.forOutput(Screen.name).tPalette.m3surfaceContainerHigh

                RowLayout {
                    id: taskRow

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.small
                    spacing: Tokens.spacing.small

                    IconButton {
                        icon: entry.modelData.done ? "check_box" : "check_box_outline_blank"
                        type: IconButton.Text
                        disabled: LifeOs.editingTask || entry.modelData.done || !entry.modelData.taskId
                        Accessible.name: entry.modelData.done ? "Tarea completada" : "Completar " + entry.modelData.title
                        onClicked: LifeOs.editTask("complete-task", [entry.modelData.taskId, String(entry.modelData.version)])
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: entry.modelData.title
                        font: Tokens.font.body.medium
                        color: entry.modelData.done ? Colours.forOutput(Screen.name).palette.m3onSurfaceVariant : Colours.forOutput(Screen.name).palette.m3onSurface
                        wrapMode: Text.Wrap
                        elide: Text.ElideRight
                        maximumLineCount: 2
                    }

                    IconButton {
                        icon: "delete"
                        type: IconButton.Text
                        disabled: LifeOs.editingTask || !entry.modelData.taskId
                        Accessible.name: "Borrar " + entry.modelData.title
                        onClicked: LifeOs.editTask("delete-task", [entry.modelData.taskId, entry.modelData.title])
                    }
                }
            }
        }

        StyledText {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Tokens.padding.small
            visible: agendaList.count === 0 && !LifeOs.plannerError
            text: LifeOs.loaded ? "Sin tareas para este día." : "Cargando agenda…"
            color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
            wrapMode: Text.WordWrap
        }
    }
}
