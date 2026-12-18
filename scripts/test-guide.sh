#!/bin/bash
# Optional local integration test. Input is a trusted MaaMacGui source checkout.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
gui="${MAA_GUI_SOURCE:?Set MAA_GUI_SOURCE to your MaaMacGui checkout}/MeoAsstMac"
probe="$1"
fixture="$(mktemp -d "$(dirname "$probe")/guide.XXXXXX")"
trap 'rm -rf "$fixture"' EXIT
contents="$fixture/Client.app/Contents"
mkdir -p "$contents/MacOS" "$contents/Frameworks"
cat > "$contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>org.example.arknights.bridge.fixture</string>
    <key>CFBundleExecutable</key><string>MAA</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST
# Exercise client selection without packaging or loading the game or MaaCore.
echo 'void fixture(void) {}' | xcrun clang -x c -dynamiclib - -o "$contents/Frameworks/libMaaCore.dylib"
codesign --force --sign - --timestamp=none "$contents/Frameworks/libMaaCore.dylib"
xcrun swiftc -parse-as-library -target arm64-apple-macos14.0 \
    "$gui/Core/MaaToolsClient.swift" "$gui/Utils/TCPConnection.swift" "$gui/Utils/ByteReader.swift" \
    "$root/Tests/GuideClient.swift" -o "$contents/MacOS/MAA"
codesign --force --sign - --timestamp=none "$fixture/Client.app"
ditto "$fixture/Client.app" "$fixture/Other.app"
python3 - "$probe" "$fixture" <<'PY'
from pathlib import Path
from subprocess import Popen, PIPE, run
import sys

probe, root = sys.argv[1], Path(sys.argv[2])
server = Popen([probe, str(root / "Client.app")], stdout=PIPE, text=True)
try:
    for line in server.stdout:
        if line.startswith("READY "):
            endpoint = "127.0.0.1:" + line.split()[1]
            break
    else:
        raise RuntimeError("probe failed to start")
    for name in ("Other", "Client"):
        exe = root / (name + ".app") / "Contents/MacOS/MAA"
        result = run([str(exe), endpoint], timeout=12, capture_output=True, text=True)
        if name == "Other":
            if result.returncode != 1:
                raise RuntimeError("Expected identical app at different path to be refused", result)
            print("PASS  same signature and bundle ID at another path refused")
        else:
            print(result.stdout, end="")
            result.check_returncode()
finally:
    server.terminate()
    print(server.communicate(timeout=3)[0].strip())
PY
