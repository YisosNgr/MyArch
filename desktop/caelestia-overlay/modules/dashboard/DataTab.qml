pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    implicitWidth: 840
    implicitHeight: layout.implicitHeight

    function dateLabel(iso: string): string {
        const parts = iso.split("-");
        return parts.length === 3 ? parts[2] + "/" + parts[1] : iso;
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        spacing: Tokens.spacing.medium

        StyledText {
            Layout.fillWidth: true
            visible: !LifeOs.loaded || LifeOs.zenError
            text: !LifeOs.loaded ? "Cargando datos de LifeOS…" : "No se pudieron leer los datos de Zen."
            color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: Tokens.spacing.medium
            rowSpacing: Tokens.spacing.medium

            SectionHeading {
                label: "Gym"
                icon: "fitness_center"
                section: "gym"
            }

            SectionHeading {
                label: "Business"
                icon: "monitoring"
                section: "finance"
            }

            ChartCard {
                heading: "Volumen de entrenamiento"
                subtitle: "Últimos días con sesiones"
                unit: "kg"
                accent: Colours.forOutput(Screen.name).palette.m3primary
                chart: LifeOs.gym.volume
                dates: true
            }

            ChartCard {
                heading: "Ingresos y gastos"
                subtitle: "6 meses hasta el último registro"
                unit: LifeOs.business.currency || "EUR"
                accent: Colours.forOutput(Screen.name).palette.m3secondary
                chart: LifeOs.business.flow
                legend: ["Ingresos", "Gastos"]
            }

            ChartCard {
                heading: "Peso corporal"
                subtitle: "Últimos registros"
                unit: "kg"
                accent: Colours.forOutput(Screen.name).palette.m3primary
                chart: LifeOs.gym.weight
                dates: true
                trend: true
            }

            ChartCard {
                heading: "Gastos por categoría"
                subtitle: "Principales categorías en el mismo periodo"
                unit: LifeOs.business.currency || "EUR"
                accent: Colours.forOutput(Screen.name).palette.m3tertiary
                chart: LifeOs.business.categories
            }
        }
    }

    component SectionHeading: RowLayout {
        id: sectionHeading

        required property string label
        required property string icon
        required property string section

        Layout.fillWidth: true
        Layout.preferredWidth: 1

        MaterialIcon {
            text: sectionHeading.icon
            fontStyle: Tokens.font.icon.medium
            color: Colours.forOutput(Screen.name).palette.m3primary
        }

        StyledText {
            Layout.fillWidth: true
            text: sectionHeading.label
            font: Tokens.font.title.medium
        }

        IconButton {
            icon: "open_in_new"
            type: IconButton.Text
            Accessible.name: "Abrir " + sectionHeading.label + " en LifeOS"
            onClicked: LifeOs.open(sectionHeading.section)
        }
    }

    component ChartCard: StyledRect {
        id: card

        required property string heading
        required property string subtitle
        required property string unit
        required property color accent
        required property var chart
        property bool dates
        property bool trend
        property var legend: []

        readonly property var labels: chart?.labels ?? []
        readonly property var values: chart?.values ?? []
        readonly property color secondaryAccent: Colours.forOutput(Screen.name).palette.m3tertiary
        readonly property var numbers: values.reduce((all, series) => all.concat(series), [])
        readonly property real low: trend && numbers.length ? Math.min(...numbers) - 0.5 : 0
        readonly property real high: Math.max(low + 1, ...numbers) + (trend ? 0.5 : 0)

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 192
        radius: Tokens.rounding.extraLarge
        color: Colours.forOutput(Screen.name).tPalette.m3surfaceContainer

        function numberText(value: real): string {
            return value.toLocaleString(Qt.locale("es_ES"), "f", Math.abs(value % 1) > 0.001 ? 1 : 0);
        }

        function level(value: real): real {
            return Math.max(0, (value - low) / (high - low));
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Tokens.padding.medium
            spacing: Tokens.spacing.extraSmall

            StyledText {
                Layout.fillWidth: true
                text: card.heading
                font: Tokens.font.title.small
            }

            StyledText {
                Layout.fillWidth: true
                text: card.subtitle
                color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                StyledText {
                    visible: card.labels.length === 0
                    anchors.centerIn: parent
                    text: LifeOs.loaded ? "Sin registros" : "Cargando…"
                    color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
                }

                Column {
                    id: scale

                    visible: card.labels.length > 0
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Tokens.font.body.small.pixelSize + 6
                    width: 58
                    spacing: Math.max(0, height - topValue.height - bottomValue.height)

                    StyledText {
                        id: topValue
                        text: card.numberText(card.high) + " " + card.unit
                        color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
                        font: Tokens.font.body.small
                    }

                    StyledText {
                        id: bottomValue
                        text: card.numberText(card.low)
                        color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
                    }
                }

                Row {
                    id: groups

                    anchors.left: scale.right
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom

                    Repeater {
                        model: card.labels

                        delegate: Item {
                            id: group

                            required property int index
                            required property string modelData

                            width: groups.width / Math.max(1, card.labels.length)
                            height: groups.height

                            Item {
                                id: plot

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.bottom: axisLabel.top
                                anchors.bottomMargin: 3

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    height: 1
                                    color: Colours.forOutput(Screen.name).palette.m3outlineVariant
                                }

                                Row {
                                    visible: !card.trend
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    spacing: 3

                                    Repeater {
                                        model: card.values

                                        delegate: Rectangle {
                                            required property int index
                                            required property var modelData

                                            width: Math.min(20, (group.width - 6) / Math.max(1, card.values.length))
                                            height: plot.height * card.level(modelData[group.index] ?? 0)
                                            anchors.bottom: parent.bottom
                                            radius: 3
                                            color: index === 0 ? card.accent : card.secondaryAccent
                                        }
                                    }
                                }

                                Rectangle {
                                    id: point

                                    visible: card.trend
                                    readonly property real centreY: plot.height * (1 - card.level(card.values[0]?.[group.index] ?? 0))
                                    x: (plot.width - width) / 2
                                    y: centreY - height / 2
                                    width: 7
                                    height: 7
                                    radius: width / 2
                                    color: card.accent
                                }

                                Rectangle {
                                    readonly property real delta: plot.height * (1 - card.level(card.values[0]?.[group.index + 1] ?? 0)) - point.centreY
                                    visible: card.trend && group.index + 1 < card.labels.length
                                    x: plot.width / 2
                                    y: point.centreY - height / 2
                                    width: Math.hypot(group.width, delta)
                                    height: 2
                                    transformOrigin: Item.Left
                                    rotation: Math.atan2(delta, group.width) * 180 / Math.PI
                                    color: card.accent
                                }

                                HoverHandler {
                                    id: hover
                                }

                                ToolTip.visible: hover.hovered
                                ToolTip.delay: 250
                                ToolTip.text: group.modelData + "\n" + card.values.map((series, index) =>
                                    (card.legend[index] ? card.legend[index] + " " : "")
                                    + card.numberText(series[group.index] ?? 0) + " " + card.unit).join("\n")
                            }

                            StyledText {
                                id: axisLabel

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                text: card.dates ? root.dateLabel(group.modelData) : group.modelData
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                color: Colours.forOutput(Screen.name).palette.m3onSurfaceVariant
                            }
                        }
                    }
                }
            }

            Row {
                visible: card.legend.length > 0 && card.labels.length > 0
                spacing: Tokens.spacing.medium

                Repeater {
                    model: card.legend

                    delegate: StyledText {
                        required property int index
                        required property string modelData

                        text: "● " + modelData
                        color: index === 0 ? card.accent : card.secondaryAccent
                    }
                }
            }
        }
    }
}
