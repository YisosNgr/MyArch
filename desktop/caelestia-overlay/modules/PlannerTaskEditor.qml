pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

Scope {
    id: root

    property date selectedDate

    Connections {
        target: LifeOs

        function onTaskEditorRequested(day: date): void {
            if (editor.active || LifeOs.editingTask)
                return;
            root.selectedDate = day;
            LifeOs.taskMessage = "";
            editor.active = true;
        }

        function onTaskCreated(): void {
            editor.active = false;
        }
    }

    LazyLoader {
        id: editor

        FloatingWindow {
            id: window

            readonly property bool canSave: titleField.text.trim().length > 0 && !LifeOs.editingTask

            title: "Nueva tarea de LifeOS"
            color: Colours.forOutput(Screen.name).palette.m3surfaceContainer
            implicitWidth: 430
            implicitHeight: form.implicitHeight + 2 * contentItem.Tokens.padding.extraLarge
            minimumSize.width: implicitWidth
            minimumSize.height: implicitHeight
            contentItem.Tokens.screen: screen?.name ?? ""

            function save(): void {
                if (canSave)
                    LifeOs.editTask("create-task", [Qt.formatDate(root.selectedDate, "yyyy-MM-dd")], titleField.text);
            }

            onVisibleChanged: {
                if (!visible)
                    editor.active = false;
            }

            Shortcut {
                sequence: "Escape"
                enabled: !LifeOs.editingTask
                onActivated: editor.active = false
            }

            ColumnLayout {
                id: form

                anchors.fill: parent
                anchors.margins: Tokens.padding.extraLarge
                spacing: Tokens.spacing.large

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.medium

                    StyledRect {
                        implicitWidth: 42
                        implicitHeight: implicitWidth
                        radius: implicitWidth / 2
                        color: Qt.alpha(Colours.forOutput(Screen.name).palette.m3primary, 0.14)

                        MaterialIcon {
                            anchors.centerIn: parent
                            text: "add_task"
                            color: Colours.forOutput(Screen.name).palette.m3primary
                            fontStyle: Tokens.font.icon.medium
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.extraSmall

                        StyledText {
                            text: "Nueva tarea"
                            font: Tokens.font.title.large
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: Qt.locale("es_ES").toString(root.selectedDate, "dddd, d 'de' MMMM")
                            color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
                            elide: Text.ElideRight
                        }
                    }
                }

                StyledTextField {
                    id: titleField

                    Layout.fillWidth: true
                    Layout.topMargin: Tokens.spacing.extraSmall
                    type: StyledTextField.Outlined
                    placeholderText: "Nombre de la tarea"
                    Accessible.name: placeholderText
                    maximumLength: 240
                    readOnly: LifeOs.editingTask
                    focus: true

                    Component.onCompleted: forceActiveFocus()
                    onAccepted: window.save()
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: LifeOs.taskMessage.length > 0
                    text: LifeOs.taskMessage
                    color: Colours.forOutput(Screen.name).palette.m3error
                    wrapMode: Text.WordWrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    Item { Layout.fillWidth: true }

                    TextButton {
                        text: "Cancelar"
                        type: TextButton.Text
                        disabled: LifeOs.editingTask
                        onClicked: editor.active = false
                    }

                    IconTextButton {
                        icon: "add"
                        text: LifeOs.editingTask ? "Guardando…" : "Añadir tarea"
                        disabled: !window.canSave
                        onClicked: window.save()
                    }
                }
            }
        }
    }
}
