#!/bin/bash
# Compila e instala Excel-Mac-Keys como agente de sesión (arranca solo al iniciar sesión).
# Dos piezas: el lanzador (Excel-Mac-Keys.app, tiene el permiso de Accesibilidad y casi nunca cambia) y el
# motor (los atajos). Actualizar sólo reemplaza el motor: el permiso se conserva.
set -euo pipefail
cd "$(dirname "$0")"

ID="ar.contablix.excel-mac-keys"
APP="$HOME/Applications/Excel-Mac-Keys.app"
MOTOR_DIR="/Library/Application Support/Excel-Mac-Keys"   # de root: ningún programa del usuario lo puede cambiar
AGENTE="$HOME/Library/LaunchAgents/$ID.plist"
LOG="$HOME/Library/Logs/excel-mac-keys.log"

command -v swiftc >/dev/null || { echo "Falta swiftc: instalá las herramientas con «xcode-select --install»."; exit 1; }

echo "→ Compilando…"
rm -rf build && mkdir -p "build/Excel-Mac-Keys.app/Contents/MacOS"
clang -O2 Lanzador/lanzador.c -o "build/Excel-Mac-Keys.app/Contents/MacOS/excel-mac-keys"
cp Info.plist "build/Excel-Mac-Keys.app/Contents/Info.plist"
codesign -f -s - -o runtime "build/Excel-Mac-Keys.app" 2>/dev/null   # runtime endurecido: ignora DYLD_*
swiftc -O Sources/main.swift -o build/excel-mac-keys-motor
codesign -f -s - -o runtime --identifier "$ID.motor" build/excel-mac-keys-motor 2>/dev/null

launchctl bootout "gui/$(id -u)/$ID" 2>/dev/null || true
# Versiones anteriores con otro nombre (Excel Teclas, Teclazo, Macanudo).
for VIEJO in ar.contablix.excel-teclas ar.contablix.teclazo ar.contablix.macanudo; do
  launchctl bootout "gui/$(id -u)/$VIEJO" 2>/dev/null || true
  rm -f "$HOME/Library/LaunchAgents/$VIEJO.plist"
done
rm -rf "$HOME/Applications/Excel Teclas.app" "$HOME/Applications/Teclazo.app" \
       "$HOME/Applications/Macanudo.app" "$HOME/Library/Application Support/Teclazo"

mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
# El motor hereda el permiso de Accesibilidad: va a una carpeta de root para que ningún otro
# programa pueda reemplazarlo. Por eso este paso pide la contraseña de administrador.
echo "→ Instalando el motor en $MOTOR_DIR (pide contraseña de administrador)…"
sudo install -d -o root -g wheel -m 755 "$MOTOR_DIR"
sudo install -o root -g wheel -m 755 build/excel-mac-keys-motor "$MOTOR_DIR/excel-mac-keys-motor"
for VIEJO in Teclazo Macanudo; do
  [ -d "/Library/Application Support/$VIEJO" ] && sudo rm -rf "/Library/Application Support/$VIEJO"
done

# El lanzador se reemplaza sólo si cambió: si es idéntico, macOS conserva el permiso.
PEDIR_PERMISO=0
if [ -d "$APP" ] && cmp -s "build/Excel-Mac-Keys.app/Contents/MacOS/excel-mac-keys" "$APP/Contents/MacOS/excel-mac-keys" \
   && cmp -s "build/Excel-Mac-Keys.app/Contents/Info.plist" "$APP/Contents/Info.plist"; then
  echo "→ Lanzador sin cambios: se conserva el permiso de Accesibilidad."
else
  echo "→ Instalando ${APP}…"
  rm -rf "$APP" && cp -R "build/Excel-Mac-Keys.app" "$APP"
  PEDIR_PERMISO=1
fi

cat > "$AGENTE" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$ID</string>
  <key>ProgramArguments</key><array><string>$APP/Contents/MacOS/excel-mac-keys</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>ThrottleInterval</key><integer>60</integer>
  <key>ProcessType</key><string>Interactive</string>
  <key>StandardOutPath</key><string>$LOG</string>
  <key>StandardErrorPath</key><string>$LOG</string>
</dict>
</plist>
PLIST
launchctl bootstrap "gui/$(id -u)" "$AGENTE"

echo
if [ "$PEDIR_PERMISO" = 1 ]; then
  echo "Listo. Falta un paso: en Configuración del Sistema → Privacidad y seguridad → Accesibilidad,"
  echo "activá «Excel-Mac-Keys». Si ya figuraba de una instalación anterior, sacalo con «−» y volvé a"
  echo "activarlo cuando reaparezca. Registro: $LOG"
  open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
else
  echo "Listo: Excel-Mac-Keys actualizado y andando. Registro: $LOG"
fi
