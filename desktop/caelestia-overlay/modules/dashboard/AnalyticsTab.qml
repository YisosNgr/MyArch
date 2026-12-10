pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls

ColumnLayout {
    id: root

    required property ScreenState screenState
    required property bool selected

    readonly property string currentView: screenState.dashboardAnalyticsView === "performance" && !Config.dashboard.showPerformance
        ? "cloud" : screenState.dashboardAnalyticsView

    spacing: Tokens.spacing.medium

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Tokens.padding.small
        Layout.rightMargin: Tokens.padding.small
        spacing: Tokens.spacing.small

        IconTextButton {
            icon: "monitoring"
            text: "Data"
            type: root.currentView === "data" ? IconTextButton.Filled : IconTextButton.Tonal
            onClicked: root.screenState.dashboardAnalyticsView = "data"
        }

        IconTextButton {
            icon: "speed"
            text: "Rendimiento"
            visible: Config.dashboard.showPerformance
            type: root.currentView === "performance" ? IconTextButton.Filled : IconTextButton.Tonal
            onClicked: root.screenState.dashboardAnalyticsView = "performance"
        }

        IconTextButton {
            icon: "cloud"
            text: "Cloud"
            type: root.currentView === "cloud" ? IconTextButton.Filled : IconTextButton.Tonal
            onClicked: root.screenState.dashboardAnalyticsView = "cloud"
        }
    }

    Loader {
        Layout.minimumWidth: 840
        Layout.fillWidth: true
        Layout.fillHeight: true
        sourceComponent: {
            switch (root.currentView) {
            case "data":
                return dataComponent;
            case "cloud":
                return cloudComponent;
            default:
                return performanceComponent;
            }
        }
    }

    Component {
        id: dataComponent

        DataTab {}
    }

    Component {
        id: performanceComponent

        Performance {}
    }

    Component {
        id: cloudComponent

        CloudTab {
            selected: root.selected
        }
    }
}
