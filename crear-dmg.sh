#!/bin/bash
# Arma Excel-Mac-Keys.app y el DMG para distribuir (build/Excel-Mac-Keys.dmg).
# Uso: ./crear-dmg.sh   (requiere las herramientas de línea de comandos de Apple)
set -euo pipefail
cd "$(dirname "$0")"
NOMBRE="Excel-Mac-Keys"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" App/Info.plist)
B=build; APP="$B/$NOMBRE.app"
rm -rf "$B" && mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "→ Compilando $NOMBRE $VERSION (Apple Silicon + Intel)…"
swiftc -O -target arm64-apple-macos13 Sources/main.swift -o "$B/motor-arm64"
swiftc -O -target x86_64-apple-macos13 Sources/main.swift -o "$B/motor-x86_64"
lipo -create "$B/motor-arm64" "$B/motor-x86_64" -output "$APP/Contents/MacOS/excel-mac-keys"
cp App/Info.plist "$APP/Contents/Info.plist"
cp App/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
# Firma ad hoc con runtime endurecido (ignora inyecciones DYLD_*). Sin cuenta de Apple Developer
# no hay notarización: la primera vez macOS pide «Abrir igualmente» (ver README).
codesign -f -s - -o runtime --identifier ar.contablix.excel-mac-keys "$APP"

echo "→ Armando el DMG…"
STAGE="$B/dmg"; mkdir -p "$STAGE/.fondo"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Aplicaciones"
cp App/fondo-dmg.tiff "$STAGE/.fondo/fondo.tiff"
RW="$B/rw.dmg"
hdiutil create -quiet -volname "$NOMBRE" -srcfolder "$STAGE" -fs HFS+ -format UDRW -ov "$RW"
DISP=$(hdiutil attach -readwrite -noverify -noautoopen "$RW" | awk '/Apple_HFS/ {print $1}')
VOL="/Volumes/$NOMBRE"
# Diseño de la ventana (fondo, íconos grandes, app a la izquierda y Aplicaciones a la derecha).
osascript <<OSA || echo "  (no se pudo acomodar la ventana con Finder: el DMG queda sin fondo)"
tell application "Finder"
  tell disk "$NOMBRE"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set the bounds of container window to {200, 120, 860, 520}
    set opts to the icon view options of container window
    set arrangement of opts to not arranged
    set icon size of opts to 112
    set text size of opts to 13
    set background picture of opts to file ".fondo:fondo.tiff"
    set position of item "$NOMBRE.app" of container window to {170, 196}
    set position of item "Aplicaciones" of container window to {490, 196}
    update without registering applications
    delay 1
    close
  end tell
end tell
OSA
sync
hdiutil detach -quiet "$DISP"
hdiutil convert -quiet "$RW" -format UDZO -imagekey zlib-level=9 -o "$B/$NOMBRE.dmg"
rm -f "$RW"
echo "Listo: $B/$NOMBRE.dmg"
