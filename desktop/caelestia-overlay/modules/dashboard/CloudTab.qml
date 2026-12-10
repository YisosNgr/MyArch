pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services

StyledRect {
    id: root

    required property bool selected

    implicitWidth: 840
    implicitHeight: 420
    radius: Tokens.rounding.extraLarge
    color: Colours.forOutput(Screen.name).tPalette.m3surfaceContainer

    function refresh(): void {
        if (selected)
            LifeOsCloud.browse(LifeOsCloud.folder, LifeOsCloud.page);
    }

    onSelectedChanged: refresh()
    Component.onCompleted: refresh()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            IconButton {
                icon: "arrow_back"
                type: IconButton.Text
                visible: LifeOsCloud.breadcrumbs.length > 0
                disabled: LifeOsCloud.busy
                Accessible.name: "Volver a la carpeta anterior"
                onClicked: {
                    const path = LifeOsCloud.breadcrumbs;
                    LifeOsCloud.browse(path.length > 1 ? path[path.length - 2].id : "", 1);
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: ["Mi Cloud"].concat(LifeOsCloud.breadcrumbs.map(folder => folder.name)).join("  /  ")
                font: Tokens.font.title.medium
                elide: Text.ElideLeft
            }

            IconButton {
                icon: "refresh"
                type: IconButton.Text
                visible: LifeOsCloud.authenticated
                disabled: LifeOsCloud.busy
                Accessible.name: "Actualizar archivos"
                onClicked: root.refresh()
            }

            IconButton {
                icon: "open_in_new"
                type: IconButton.Text
                Accessible.name: "Abrir Cloud en LifeOS"
                onClicked: LifeOs.open("cloud")
            }

            IconButton {
                icon: "logout"
                type: IconButton.Text
                visible: LifeOsCloud.authenticated
                disabled: LifeOsCloud.busy
                Accessible.name: "Cerrar sesión del panel"
                onClicked: LifeOsCloud.start("logout", [])
            }

            IconTextButton {
                icon: "upload"
                text: "Subir archivo"
                visible: LifeOsCloud.authenticated
                disabled: LifeOsCloud.busy
                onClicked: LifeOsCloud.start("upload", [LifeOsCloud.folder, String(LifeOsCloud.page)])
            }
        }

        ListView {
            id: fileList

            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: LifeOsCloud.authenticated
            clip: true
            model: LifeOsCloud.entries
            spacing: Tokens.spacing.extraSmall
            ScrollBar.vertical: ScrollBar {}

            delegate: StyledRect {
                id: file

                required property var modelData
                readonly property bool folder: modelData.kind === "folder"

                width: fileList.width - Tokens.padding.large
                height: 44
                radius: Tokens.rounding.medium
                color: Colours.forOutput(Screen.name).tPalette.m3surfaceContainerHigh

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Tokens.padding.medium
                    anchors.rightMargin: Tokens.padding.small
                    spacing: Tokens.spacing.medium

                    MaterialIcon {
                        text: file.folder ? "folder" : "draft"
                        fontStyle: Tokens.font.icon.medium
                        color: file.folder ? Colours.forOutput(Screen.name).palette.m3primary : Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: file.modelData.name
                        font: Tokens.font.body.medium
                        elide: Text.ElideRight
                    }

                    StyledText {
                        visible: !file.folder
                        text: file.folder ? "" : Units.formatBytes(Number(file.modelData.size))
                        color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
                    }

                    IconButton {
                        icon: file.folder ? "chevron_right" : "download"
                        type: IconButton.Text
                        disabled: LifeOsCloud.busy
                        Accessible.name: (file.folder ? "Abrir " : "Descargar ") + file.modelData.name
                        onClicked: {
                            if (file.folder)
                                LifeOsCloud.browse(file.modelData.id, 1);
                            else
                                LifeOsCloud.start("download", [file.modelData.id, file.modelData.name, file.modelData.size, file.modelData.checksum || ""]);
                        }
                    }
                }

                StateLayer {
                    visible: file.folder
                    disabled: !file.folder || LifeOsCloud.busy
                    color: Colours.forOutput(Screen.name).palette.m3onSurface
                    onClicked: LifeOsCloud.browse(file.modelData.id, 1)
                }
            }

            StyledText {
                anchors.centerIn: parent
                visible: fileList.count === 0 && !LifeOsCloud.busy
                text: "Esta carpeta está vacía."
                color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignCenter
            visible: !LifeOsCloud.authenticated
            spacing: Tokens.spacing.medium

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                text: "cloud_lock"
                fontStyle: Tokens.font.icon.large
                color: Colours.forOutput(Screen.name).palette.m3primary
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: !LifeOsCloud.loaded ? "Conectando con LifeOS Cloud…" : "Conecta tu cuenta de LifeOS para ver tus archivos."
                color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
            }

            IconTextButton {
                Layout.alignment: Qt.AlignHCenter
                icon: "login"
                text: "Iniciar sesión"
                disabled: LifeOsCloud.busy
                onClicked: LifeOsCloud.start("login", [])
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small
            visible: LifeOsCloud.authenticated || LifeOsCloud.status.length > 0

            StyledText {
                Layout.fillWidth: true
                text: LifeOsCloud.status || (LifeOsCloud.busy ? "Cargando…" :
                    LifeOsCloud.authenticated ? qsTr("%1 elementos").arg(LifeOsCloud.total) : "")
                color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
                elide: Text.ElideRight
            }

            ProgressBar {
                Layout.preferredWidth: 128
                visible: LifeOsCloud.busy && LifeOsCloud.fraction >= 0
                value: Math.max(0, Math.min(1, LifeOsCloud.fraction))
            }

            IconButton {
                icon: "chevron_left"
                type: IconButton.Text
                visible: LifeOsCloud.total > LifeOsCloud.pageSize
                disabled: LifeOsCloud.busy || LifeOsCloud.page <= 1
                Accessible.name: "Página anterior"
                onClicked: LifeOsCloud.browse(LifeOsCloud.folder, LifeOsCloud.page - 1)
            }

            StyledText {
                visible: LifeOsCloud.total > LifeOsCloud.pageSize
                text: String(LifeOsCloud.page)
            }

            IconButton {
                icon: "chevron_right"
                type: IconButton.Text
                visible: LifeOsCloud.total > LifeOsCloud.pageSize
                disabled: LifeOsCloud.busy || LifeOsCloud.page * LifeOsCloud.pageSize >= LifeOsCloud.total
                Accessible.name: "Página siguiente"
                onClicked: LifeOsCloud.browse(LifeOsCloud.folder, LifeOsCloud.page + 1)
            }
        }
    }
}
