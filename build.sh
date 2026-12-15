#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p build
FLAGS=(-target x86_64-apple-macos14.0 -swift-version 5)
STALE=/Library/Developer/CommandLineTools/usr/include/swift/module.modulemap
if [[ -f $STALE && -f ${STALE:h}/bridging.modulemap ]]; then
  # shortcut: hides a stale 2023 CLT modulemap that redefines SwiftBridging; drop once CLT is reinstalled cleanly
  : > build/empty.modulemap
  print -r -- "{\"version\":0,\"case-sensitive\":\"false\",\"roots\":[{\"type\":\"file\",\"name\":\"$STALE\",\"external-contents\":\"$PWD/build/empty.modulemap\"}]}" > build/overlay.yaml
  FLAGS+=(-vfsoverlay build/overlay.yaml -Xcc -ivfsoverlay -Xcc build/overlay.yaml)
fi

case "${1:-}" in
  test)
    SRCS=()
    for f in Sources/Geometry.swift Sources/Shortcuts.swift; do [[ -f $f ]] && SRCS+=($f); done
    swiftc $FLAGS $SRCS Tests/main.swift -o build/tests
    build/tests
    ;;
  app|install)
    print -u2 "not yet implemented"
    exit 1
    ;;
  *)
    print -u2 "usage: build.sh test|app|install"
    exit 2
    ;;
esac
