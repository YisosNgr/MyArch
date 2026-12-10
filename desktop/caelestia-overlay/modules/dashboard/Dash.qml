import "dash"
import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

ColumnLayout {
    id: root

    required property ScreenState screenState

    property date selectedDate: new Date()

    function pickDate(date: date): void {
        selectedDate = date;
        const month = screenState.dashboardDate;
        if (date.getMonth() !== month.getMonth() || date.getFullYear() !== month.getFullYear())
            screenState.dashboardDate = new Date(date.getFullYear(), date.getMonth(), 1);
    }

    Component.onCompleted: pickDate(selectedDate)

    spacing: Tokens.spacing.medium

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.medium

        Rect {
            Layout.preferredWidth: dateTime.implicitWidth
            Layout.fillHeight: true

            radius: Tokens.rounding.large

            DateTime {
                id: dateTime
            }
        }

        Rect {
            Layout.fillWidth: true
            Layout.preferredWidth: 378
            Layout.preferredHeight: calendar.implicitHeight

            radius: Tokens.rounding.extraLarge

            Calendar {
                id: calendar

                screenState: root.screenState
                selectedDate: root.selectedDate
                onDatePicked: value => root.pickDate(value)
            }
        }

        Rect {
            Layout.preferredWidth: resources.implicitWidth
            Layout.fillHeight: true

            radius: Tokens.rounding.large

            Resources {
                id: resources
            }
        }

        Rect {
            Layout.preferredWidth: 278
            Layout.fillHeight: true

            radius: Tokens.rounding.extraLarge

            PlannerAgenda {
                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                selectedDate: root.selectedDate
                onDatePicked: value => root.pickDate(value)
            }
        }
    }

    PomodoroCard {
        Layout.fillWidth: true
    }

    component Rect: StyledRect {
        color: Colours.forOutput(Screen.name).tPalette.m3surfaceContainer
    }
}
