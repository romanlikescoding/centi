#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p build
MIN_OS=14.0
FLAGS=(-swift-version 5)
HOST=(-target $(uname -m)-apple-macos$MIN_OS)  # tests and build tools run on this Mac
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
    swiftc $FLAGS $HOST $SRCS Tests/main.swift -o build/tests
    build/tests
    ;;
  app|install)
    rm -rf build/centi.app
    mkdir -p build/centi.app/Contents/MacOS
    # Universal binary: Apple Silicon and Intel.
    for arch in arm64 x86_64; do
      swiftc $FLAGS -target $arch-apple-macos$MIN_OS -O Sources/*.swift \
        -framework AppKit -framework Carbon -framework ServiceManagement -o build/centi-$arch
    done
    lipo -create build/centi-arm64 build/centi-x86_64 -output build/centi.app/Contents/MacOS/centi
    cp Resources/Info.plist build/centi.app/Contents/Info.plist
    if [[ ! -f build/centi.icns || Tools/make-icon.swift -nt build/centi.icns ]]; then
      swiftc $FLAGS $HOST Tools/make-icon.swift -o build/make-icon
      rm -rf build/centi.iconset
      build/make-icon build/centi.iconset
      iconutil -c icns build/centi.iconset -o build/centi.icns
    fi
    mkdir -p build/centi.app/Contents/Resources
    cp build/centi.icns build/centi.app/Contents/Resources/centi.icns
    # A stable identity keeps macOS's Accessibility grant across rebuilds (see Tools/make-signing-cert.sh).
    IDENTITY=${CENTI_SIGN_IDENTITY:-}
    if [[ -z $IDENTITY ]] && security find-identity -v -p codesigning | grep -q '"centi Local Signing"'; then
      IDENTITY="centi Local Signing"
    fi
    codesign --force --sign "${IDENTITY:--}" build/centi.app
    if [[ $1 == install ]]; then
      pkill -x centi || true
      for _ in {1..30}; do pgrep -x centi >/dev/null || break; sleep 0.1; done
      mkdir -p ~/Applications
      rm -rf ~/Applications/centi.app
      cp -R build/centi.app ~/Applications/centi.app
      open ~/Applications/centi.app
      if [[ -z $IDENTITY ]]; then
        print "If windows stop moving after a rebuild: run \`tccutil reset Accessibility io.github.romanlikescoding.centi\`, relaunch centi, and grant access again."
        print "To make the permission stick across rebuilds, run Tools/make-signing-cert.sh once."
      fi
    fi
    ;;
  dmg)
    # Needs dmgbuild: pip3 install --user dmgbuild
    "$0" app
    swiftc $FLAGS $HOST Tools/make-dmg-background.swift -o build/make-dmg-background
    build/make-dmg-background build/dmg-background.png 1
    build/make-dmg-background build/dmg-background@2x.png 2
    tiffutil -cathidpicheck build/dmg-background.png build/dmg-background@2x.png -out build/dmg-background.tiff
    rm -f build/centi.dmg
    python3 -m dmgbuild -s Tools/dmg-settings.py centi build/centi.dmg
    ;;
  *)
    print -u2 "usage: build.sh test|app|install|dmg"
    exit 2
    ;;
esac
