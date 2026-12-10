pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

Singleton {
    id: root

    property var agenda: []
    property var localHabits: []
    property var accountHabits: []
    property var gym: ({})
    property var business: ({})
    property bool plannerError
    property bool zenError
    property bool loaded
    property double lastAttempt: 0
    property bool refreshQueued
    property string taskMessage
    property string lastDeletedTask

    signal taskEditorRequested(date day)
    signal taskCreated()

    readonly property bool editingTask: taskWriter.running

    readonly property url portal: Quickshell.env("MYARCH_LIFEOS_URL") || "about:blank"
    readonly property var habits: accountHabits.concat(localHabits.filter(local =>
        !accountHabits.some(account => account.name === local.name && account.frequency === local.frequency)))

    function refresh(): void {
        if (reader.running || Date.now() - lastAttempt < 29000)
            return;
        lastAttempt = Date.now();
        reader.running = true;
    }

    function agendaFor(day: string): var {
        return agenda.filter(entry => entry.kind === "Tarea" && entry.first_day === day);
    }

    function refreshAgenda(): void {
        lastAttempt = 0;
        if (reader.running)
            refreshQueued = true;
        else
            refresh();
    }

    function editTask(action: string, args: var, title = ""): void {
        if (editingTask)
            return;
        taskMessage = "";
        taskWriter.titleInput = title;
        taskWriter.command = ["/usr/bin/python3", Paths.toLocalFile(Qt.resolvedUrl("../scripts/lifeos-cloud.py")),
            action].concat(args);
        taskWriter.running = true;
    }

    function acceptTaskUpdate(result: var): void {
        if (result.taskCompleted) {
            agenda = agenda.map(entry => entry.taskId === result.taskCompleted
                ? Object.assign({}, entry, { done: true, version: result.version }) : entry);
            refreshAgenda();
        } else if (result.taskDeleted) {
            agenda = agenda.filter(entry => entry.taskId !== result.taskDeleted);
            lastDeletedTask = result.taskDeleted;
            refreshAgenda();
        } else if (result.taskRestored) {
            lastDeletedTask = "";
            refreshAgenda();
        } else if (result.taskCreated) {
            refreshAgenda();
            taskCreated();
        } else if (result.error) {
            taskMessage = result.error;
            if (result.httpStatus === 409 || result.httpStatus === 404)
                refreshAgenda();
            Quickshell.execDetached(["notify-send", "--app-name=LifeOS Planner", "--", "LifeOS Planner", result.error]);
        }
    }

    function open(section: string): void {
        Quickshell.execDetached(["zen-browser", "--new-tab", portal.toString() + "#" + section]);
    }

    Process {
        id: reader
        command: ["/usr/bin/python3", Paths.toLocalFile(Qt.resolvedUrl("../scripts/lifeos-dashboard.py"))]
        onExited: {
            if (root.refreshQueued) Qt.callLater(() => {
                root.refreshQueued = false;
                root.refresh();
            });
        }
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const report = JSON.parse(text);
                    if (!report.plannerError) {
                        if (!root.refreshQueued)
                            root.agenda = report.agenda;
                        root.accountHabits = report.accountHabits;
                    }
                    if (!report.zenError) {
                        root.localHabits = report.localHabits;
                        root.gym = report.gym;
                        root.business = report.business;
                    }
                    root.plannerError = !!report.plannerError;
                    root.zenError = !!report.zenError;
                } catch (_) {
                    root.plannerError = true;
                    root.zenError = true;
                }
                root.loaded = true;
            }
        }
    }

    Process {
        id: taskWriter

        property string titleInput
        stdinEnabled: true

        onStarted: {
            if (titleInput) {
                write(JSON.stringify(titleInput) + "\n");
                titleInput = "";
            }
        }

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.acceptTaskUpdate(JSON.parse(text));
                } catch (_) {
                    root.taskMessage = "No se pudo confirmar el cambio en Planner.";
                }
            }
        }
    }
}
