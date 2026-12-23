#!/bin/zsh
# Build and install the locally signed arm64 Release of Pop.
set -euo pipefail
zmodload zsh/datetime
cd "${0:A:h}"
start=$EPOCHREALTIME

# Match the repository's per-checkout Xcode cache without cleaning it.
checkout=$(/usr/bin/python3 -B - <<'PY'
from pathlib import Path
from runpy import run_path
print(run_path(".agents/scripts/prewarm-source-packages.py")["checkout_dir_name"](Path.cwd()))
PY
)
derived="$HOME/Library/Developer/Xcode/DerivedData/Easydict-Agent/$checkout"
product="$derived/Build/Products/Release/Pop.app"
dest=/Applications/Pop.app
log=$(mktemp -t pop-build)
echo "正在构建 Pop Release (arm64)…"
if ! xcodebuild -project Easydict.xcodeproj -scheme Easydict -configuration Release \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath "$derived" \
    -disableAutomaticPackageResolution -skipPackageUpdates ARCHS=arm64 ONLY_ACTIVE_ARCH=YES build >"$log" 2>&1; then
    tail -30 "$log" >&2
    echo "构建失败，日志位于 $log" >&2
    exit 1
fi
built=$EPOCHREALTIME
printf '构建 %.2f 秒，Swift 编译任务 %s 个\n' $((built-start)) "$(grep -c '^SwiftCompile normal arm64 Compiling' "$log" || true)"
rm "$log"

stage=$(mktemp -d /Applications/.pop-install.XXXXXXXX)
trap 'rm -rf "$stage"' EXIT
ditto "$product" "$stage/Pop.app"
[[ $(lipo -archs "$stage/Pop.app/Contents/MacOS/Pop") == arm64 ]] || { echo '架构不匹配' >&2; exit 1; }
requirement='identifier "ariakeumi.pop" and certificate leaf[subject.CN] = "Pop Local Code Signing"'
codesign --verify --deep --strict -R="$requirement" "$stage/Pop.app"
if [[ -e "$dest" ]]; then
    # A different certificate with the same name would lose privacy grants.
    previous=$(codesign -dr - "$dest" 2>&1 | sed -n 's/^designated => //p')
    [[ -n "$previous" ]] || { echo '无法确认已安装版本的签名身份' >&2; exit 1; }
    codesign --verify -R="$previous" "$stage/Pop.app"
fi

/usr/bin/swift - "$stage/Pop.app" "$dest" <<'SWIFT'
import AppKit
let source = URL(fileURLWithPath: CommandLine.arguments[1])
let dest = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
let manager = FileManager.default
for app in NSRunningApplication.runningApplications(withBundleIdentifier: "ariakeumi.pop")
    where app.bundleURL == dest {
    app.terminate()
    for _ in 0..<100 where !app.isTerminated {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
    }
    guard app.isTerminated else { print("请先退出 Pop"); exit(1) }
}
func swapApps() {
    guard renamex_np(source.path, dest.path, UInt32(RENAME_SWAP)) == 0 else {
        perror("无法替换 Pop")
        exit(1)
    }
}
let replacing = manager.fileExists(atPath: dest.path)
if replacing {
    swapApps()
} else {
    try manager.moveItem(at: source, to: dest)
}
let launch = Process()
launch.executableURL = URL(fileURLWithPath: "/usr/bin/open")
launch.arguments = [dest.path]
do {
    try launch.run()
    launch.waitUntilExit()
    guard launch.terminationStatus == 0 else { throw CocoaError(.executableLoad) }
} catch {
    if replacing { swapApps() }
    print("无法启动 Pop", error)
    exit(1)
}
SWIFT
printf '安装及启动请求 %.2f 秒，总计 %.2f 秒\n' $((EPOCHREALTIME-built)) $((EPOCHREALTIME-start))
