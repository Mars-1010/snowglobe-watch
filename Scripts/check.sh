#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
check_dir="$(mktemp -d "${TMPDIR:-/tmp}/snowglobe-check.XXXXXX")"
trap 'rm -rf "$check_dir"' EXIT
swiftc -frontend -parse iOSApp/*.swift Shared/MotionPacket.swift
swiftc -frontend -parse WatchApp/*.swift Shared/MotionPacket.swift
swiftc -module-cache-path "$check_dir/module-cache" Shared/MotionPacket.swift Tests/Protocol/main.swift -o "$check_dir/protocol-check"
"$check_dir/protocol-check"
node --check Preview/game.js
plutil -lint Snowglobe.xcodeproj/project.pbxproj Configuration/iOSApp-Info.plist Configuration/WatchApp-Info.plist
printf '%s\n' 'PASS: Swift syntax, protocol execution, JS syntax, project/plist structure'
