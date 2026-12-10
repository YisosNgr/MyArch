pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

Singleton {
    id: root

    property bool loaded
    property bool authenticated
    property bool received
    property string operation
    property string status
    property real fraction: -1
    property var entries: []
    property var breadcrumbs: []
    property int page: 1
    property int pageSize: 100
    property int total

    readonly property string folder: breadcrumbs.length ? breadcrumbs[breadcrumbs.length - 1].id : ""
    readonly property bool busy: worker.running

    function start(action: string, args: var): void {
        if (busy)
            return;
        received = false;
        operation = action;
        status = "";
        fraction = -1;
        worker.command = ["/usr/bin/python3", Paths.toLocalFile(Qt.resolvedUrl("../scripts/lifeos-cloud.py")), action].concat(args || []);
        worker.running = true;
    }

    function browse(destination: string, index: int): void {
        start("list", [destination, String(index)]);
    }

    function update(message: var): void {
        received = true;
        if (message.signedOut) {
            authenticated = false;
            entries = [];
            breadcrumbs = [];
            page = 1;
            total = 0;
        }
        if (message.listing) {
            const listing = message.listing;
            entries = listing.entries;
            breadcrumbs = listing.breadcrumbs;
            page = listing.page;
            pageSize = listing.pageSize;
            total = listing.total;
            authenticated = true;
        }
        if (message.progress)
            status = message.progress;
        if (message.error || message.message)
            status = message.error || message.message;
        fraction = message.fraction ?? -1;
        if (message.message)
            Quickshell.execDetached(["notify-send", "--app-name=LifeOS Cloud", "--", "LifeOS Cloud", message.message]);
        else if (message.error && (operation === "upload" || operation === "download"))
            Quickshell.execDetached(["notify-send", "--app-name=LifeOS Cloud", "--", "LifeOS Cloud", message.error]);
    }

    Process {
        id: worker

        stdout: SplitParser {
            onRead: line => {
                try {
                    root.update(JSON.parse(line));
                } catch (_) {
                    root.status = "No se pudo leer la respuesta de Cloud.";
                }
            }
        }

        onExited: {
            root.loaded = true;
            if (!root.received)
                root.status = "No se pudo iniciar LifeOS Cloud.";
        }
    }
}
