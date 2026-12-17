set -eu
cd "$(dirname "$0")"
mkdir -p Pengu.app/Contents/MacOS
cp Info.plist Pengu.app/Contents/
swiftc -module-cache-path "$PWD/.swift-cache" "${1:-main.swift}" -o Pengu.app/Contents/MacOS/Pengu
codesign --force --sign - Pengu.app
