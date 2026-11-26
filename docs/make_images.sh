#!/bin/sh
# Regenerates the README pictures in docs/ from the app's real code, using demo commands only.
# Needs Screen Recording permission for your terminal. Briefly shows a second PilotLight in the menu bar.
set -e
cd "$(dirname "$0")/.."
T=$(mktemp -d)
trap 'pkill -f "$T/demo"; rm -rf "$T"' EXIT # never leave a demo app behind, even on error
D=$PWD

# Light gallery: the app's code without its startup, plus docs/gallery.swift as main.
sed '/^UserDefaults.standard.register(defaults: \[/,$d' PilotLight.swift > "$T/core.swift"
cp docs/gallery.swift "$T/main.swift"
swiftc "$T/core.swift" "$T/main.swift" -o "$T/gallery"
"$T/gallery"

# Demo app: the app's code with docs/demo.swift as its startup.
{ sed '/^let app = NSApplication.shared/,$d' PilotLight.swift; cat docs/demo.swift; } > "$T/demo.swift"
swiftc "$T/demo.swift" -o "$T/demo"
swiftc docs/compose.swift -o "$T/compose"
cat > "$T/win.swift" <<'EOF'
import Cocoa
let pid = Int(CommandLine.arguments[1])!, minLayer = Int(CommandLine.arguments[2])!
for w in CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
where (w[kCGWindowOwnerPID as String] as? Int) == pid && (w[kCGWindowLayer as String] as! Int) >= minLayer { print(w[kCGWindowNumber as String]!); break }
EOF
swiftc "$T/win.swift" -o "$T/win"

STYLE="-style image -onImage $D/icon/flame-lit.png -offImage $D/icon/flame-stale.png -imageTemplate NO -size 13"
SSH="ssh -N -o BatchMode=yes -o ConnectTimeout=3 -o ExitOnForwardFailure=yes -L 8080:localhost:80 you@192.0.2.10"

menu() { # menu <out> <delay> <command>
    DEMO=menu DEMO_DELAY=$2 "$T/demo" -command "$3" $STYLE > "$T/out" 2>/dev/null &
    pid=$!
    while ! grep -q ITEM "$T/out"; do sleep 0.2; done
    sleep 0.3
    set -- "$1" $(grep ITEM "$T/out" | cut -d' ' -f2-)
    screencapture -x -R "$2,$3,$4,$5" "$T/item.png"
    sleep 1.5
    screencapture -x -l "$("$T/win" $pid 1)" "$T/menu.png"
    "$T/compose" "$T/item.png" "$T/menu.png" "$1"
    kill $pid
}
menu docs/menu-running.png 2 "caffeinate -di"
menu docs/menu-stopped.png 6 "$SSH"

DEMO=settings DEMO_DELAY=2 "$T/demo" -command "$SSH" $STYLE >/dev/null 2>&1 &
pid=$!
while [ -z "$("$T/win" $pid 0)" ]; do sleep 0.3; done
sleep 1
screencapture -x -l "$("$T/win" $pid 0)" docs/settings.png
kill $pid
ls docs/*.png
