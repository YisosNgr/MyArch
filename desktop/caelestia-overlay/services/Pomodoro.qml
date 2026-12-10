pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property int studyMs: 25 * 60 * 1000
    readonly property int breakMs: 5 * 60 * 1000

    property bool isBreak
    property int remainingMs: studyMs
    property double deadlineMs

    signal phaseFinished(bool finishedBreak)

    readonly property int durationMs: isBreak ? breakMs : studyMs
    readonly property bool running: deadlineMs > 0
    readonly property real progress: 1 - remainingMs / durationMs

    readonly property string display: {
        const seconds = Math.ceil(remainingMs / 1000);
        const minutes = Math.floor(seconds / 60);
        return String(minutes).padStart(2, "0") + ":" + String(seconds % 60).padStart(2, "0");
    }

    function toggle(): void {
        if (running) {
            sync();
            deadlineMs = 0;
        } else {
            deadlineMs = Date.now() + remainingMs;
        }
    }

    function reset(): void {
        deadlineMs = 0;
        remainingMs = durationMs;
    }

    function changePhase(): void {
        isBreak = !isBreak;
        reset();
    }

    function sync(): void {
        if (!running)
            return;
        remainingMs = Math.max(0, Math.min(durationMs, deadlineMs - Date.now()));
        if (remainingMs > 0)
            return;

        const finishedBreak = isBreak;
        changePhase();
        phaseFinished(finishedBreak);
    }

    Timer {
        interval: 250
        repeat: true
        running: root.running
        onTriggered: root.sync()
    }
}
