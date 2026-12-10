#!/bin/bash
# Compila e instala Teclazo como agente de sesión (arranca solo al iniciar sesión).
# Dos piezas: el lanzador (Teclazo.app, tiene el permiso de Accesibilidad y casi nunca cambia) y el
# motor (los atajos). Actualizar sólo reemplaza el motor: el permiso se conserva.
set -euo pipefail
cd "$(dirname "$0")"

ID="ar.contablix.teclazo"
APP="$HOME/Applications/Teclazo.app"
MOTOR_DIR="/Library/Application Support/Teclazo"   # de root: ningún programa del usuario lo puede cambiar
AGENTE="$HOME/Library/LaunchAgents/$ID.plist"
LOG="$HOME/Library/Logs/teclazo.log"

command -v swiftc >/dev/null || { echo "Falta swiftc: instalá las herramientas con «xcode-select --install»."; exit 1; }

echo "→ Compilando…"
rm -rf build && mkdir -p "build/Teclazo.app/Contents/MacOS"
clang -O2 Lanzador/lanzador.c -o "build/Teclazo.app/Contents/MacOS/teclazo"
cp Info.plist "build/Teclazo.app/Contents/Info.plist"
codesign -f -s - -o runtime "build/Teclazo.app" 2>/dev/null   # runtime endurecido: ignora DYLD_*
swiftc -O Sources/main.swift -o build/teclazo-motor
codesign -f -s - -o runtime --identifier "$ID.motor" build/teclazo-motor 2>/dev/null

launchctl bootout "gui/$(id -u)/$ID" 2>/dev/null || true
# Versiones anteriores con otro nombre.
launchctl bootout "gui/$(id -u)/ar.contablix.excel-teclas" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/ar.contablix.excel-teclas.plist"
rm -rf "$HOME/Applications/Excel Teclas.app"

mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
# El motor hereda el permiso de Accesibilidad: va a una carpeta de root para que ningún otro
# programa pueda reemplazarlo. Por eso este paso pide la contraseña de administrador.
echo "→ Instalando el motor en $MOTOR_DIR (pide contraseña de administrador)…"
sudo install -d -o root -g wheel -m 755 "$MOTOR_DIR"
sudo install -o root -g wheel -m 755 build/teclazo-motor "$MOTOR_DIR/teclazo-motor"
rm -rf "$HOME/Library/Application Support/Teclazo"   # ubicación de una versión anterior

# El lanzador se reemplaza sólo si cambió: si es idéntico, macOS conserva el permiso.
PEDIR_PERMISO=0
if [ -d "$APP" ] && cmp -s "build/Teclazo.app/Contents/MacOS/teclazo" "$APP/Contents/MacOS/teclazo" \
   && cmp -s "build/Teclazo.app/Contents/Info.plist" "$APP/Contents/Info.plist"; then
  echo "→ Lanzador sin cambios: se conserva el permiso de Accesibilidad."
else
  echo "→ Instalando ${APP}…"
  rm -rf "$APP" && cp -R "build/Teclazo.app" "$APP"
  PEDIR_PERMISO=1
fi

cat > "$AGENTE" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$ID</string>
  <key>ProgramArguments</key><array><string>$APP/Contents/MacOS/teclazo</string></array>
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
  echo "activá «Teclazo». Si ya figuraba de una instalación anterior, sacalo con «−» y volvé a"
  echo "activarlo cuando reaparezca. Registro: $LOG"
  open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
else
  echo "Listo: Teclazo actualizado y andando. Registro: $LOG"
fi
