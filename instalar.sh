#!/bin/bash
# Compila e instala Excel Teclas como agente de sesión (arranca solo al iniciar sesión).
# Volver a correrlo actualiza: macOS pide de nuevo el permiso de Accesibilidad.
set -euo pipefail
cd "$(dirname "$0")"

ID="ar.contablix.excel-teclas"
APP="$HOME/Applications/Excel Teclas.app"
AGENTE="$HOME/Library/LaunchAgents/$ID.plist"
LOG="$HOME/Library/Logs/excel-teclas.log"

command -v swiftc >/dev/null || { echo "Falta swiftc: instalá las herramientas con «xcode-select --install»."; exit 1; }

echo "→ Compilando…"
rm -rf build && mkdir -p "build/Excel Teclas.app/Contents/MacOS"
swiftc -O Sources/main.swift -o "build/Excel Teclas.app/Contents/MacOS/excel-teclas"
cp Info.plist "build/Excel Teclas.app/Contents/Info.plist"
codesign -f -s - "build/Excel Teclas.app"

echo "→ Instalando en ${APP}…"
launchctl bootout "gui/$(id -u)/$ID" 2>/dev/null || true
mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
rm -rf "$APP" && cp -R "build/Excel Teclas.app" "$APP"

cat > "$AGENTE" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$ID</string>
  <key>ProgramArguments</key><array><string>$APP/Contents/MacOS/excel-teclas</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>ThrottleInterval</key><integer>60</integer>
  <key>ProcessType</key><string>Interactive</string>
  <key>StandardOutPath</key><string>$LOG</string>
  <key>StandardErrorPath</key><string>$LOG</string>
</dict>
</plist>
PLIST

# Un permiso de una versión anterior queda «activado» pero ya no vale: se borra para que macOS
# lo vuelva a pedir limpio.
tccutil reset Accessibility "$ID" >/dev/null 2>&1 || true
launchctl bootstrap "gui/$(id -u)" "$AGENTE"

echo
echo "Listo. Falta un paso: en Configuración del Sistema → Privacidad y seguridad → Accesibilidad,"
echo "activá «Excel Teclas». En unos segundos empieza a andar (registro: $LOG)."
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
