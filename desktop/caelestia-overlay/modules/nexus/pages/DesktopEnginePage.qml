pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.modules.nexus.common

PageBase {
    id: root

    title: Tr.tr("Desktop")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.cappedWidth
        spacing: Tokens.spacing.small

        RowButton {
            readonly property var manager: DesktopEntries.applications.values.find(
                entry => entry.id === "desktop-engine-manager"
            )
            first: true
            last: true
            disabled: !manager
            text: Tr.tr("Desktop Manager")
            subtext: manager ? Tr.tr("Themes, previews and profiles") : Tr.tr("Desktop Manager entry is unavailable")
            icon: "wallpaper"
            trailingIcon: "open_in_new"
            onClicked: manager?.execute()
        }

        RowButton {
            readonly property var studio: DesktopEntries.applications.values.find(entry => entry.id === "desktop-engine-manager")?.actions
                .find(action => action.id === "WidgetStudio")
            first: true
            last: true
            disabled: !studio
            text: "Widget Studio"
            subtext: "Organizar y personalizar widgets"
            icon: "widgets"
            trailingIcon: "open_in_new"
            onClicked: studio?.execute()
        }

        // desktop-engine-controller:begin
        DesktopEngineControllerPanel {}
        // desktop-engine-controller:end
    }
}
