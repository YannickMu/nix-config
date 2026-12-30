pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.singletons

// Runs cava (settings: cava.conf next to this file) only while music plays and
// exposes its bars as values from 0 to 1, low to high frequencies.
Singleton {
    id: root

    property var values: []
    property int barCount: 0

    Process {
        running: Music.playing
        command: ["cava", "-p", Quickshell.shellPath("modules/visualizer/cava.conf")]
        stdout: SplitParser {
            onRead: data => {
                const bars = data.split(";").filter(v => v !== "").map(v => Math.min(1, parseInt(v, 10) / 1000));
                if (bars.length !== root.barCount)
                    root.barCount = bars.length;
                root.values = bars;
            }
        }
        // Let the bars sink back down instead of freezing mid-air
        onExited: root.values = root.values.map(() => 0)
    }
}
