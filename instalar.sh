#!/bin/bash
# Compila e instala Macanudo como agente de sesión (arranca solo al iniciar sesión).
# Dos piezas: el lanzador (Macanudo.app, tiene el permiso de Accesibilidad y casi nunca cambia) y el
# motor (los atajos). Actualizar sólo reemplaza el motor: el permiso se conserva.
set -euo pipefail
cd "$(dirname "$0")"

ID="ar.contablix.macanudo"
APP="$HOME/Applications/Macanudo.app"
MOTOR_DIR="/Library/Application Support/Macanudo"   # de root: ningún programa del usuario lo puede cambiar
AGENTE="$HOME/Library/LaunchAgents/$ID.plist"
LOG="$HOME/Library/Logs/macanudo.log"

command -v swiftc >/dev/null || { echo "Falta swiftc: instalá las herramientas con «xcode-select --install»."; exit 1; }

echo "→ Compilando…"
rm -rf build && mkdir -p "build/Macanudo.app/Contents/MacOS"
clang -O2 Lanzador/lanzador.c -o "build/Macanudo.app/Contents/MacOS/macanudo"
cp Info.plist "build/Macanudo.app/Contents/Info.plist"
codesign -f -s - -o runtime "build/Macanudo.app" 2>/dev/null   # runtime endurecido: ignora DYLD_*
swiftc -O Sources/main.swift -o build/macanudo-motor
codesign -f -s - -o runtime --identifier "$ID.motor" build/macanudo-motor 2>/dev/null

launchctl bootout "gui/$(id -u)/$ID" 2>/dev/null || true
# Versiones anteriores con otro nombre (Excel Teclas, Teclazo).
for VIEJO in ar.contablix.excel-teclas ar.contablix.teclazo; do
  launchctl bootout "gui/$(id -u)/$VIEJO" 2>/dev/null || true
  rm -f "$HOME/Library/LaunchAgents/$VIEJO.plist"
done
rm -rf "$HOME/Applications/Excel Teclas.app" "$HOME/Applications/Teclazo.app" \
       "$HOME/Library/Application Support/Teclazo"

mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
# El motor hereda el permiso de Accesibilidad: va a una carpeta de root para que ningún otro
# programa pueda reemplazarlo. Por eso este paso pide la contraseña de administrador.
echo "→ Instalando el motor en $MOTOR_DIR (pide contraseña de administrador)…"
sudo install -d -o root -g wheel -m 755 "$MOTOR_DIR"
sudo install -o root -g wheel -m 755 build/macanudo-motor "$MOTOR_DIR/macanudo-motor"
[ -d "/Library/Application Support/Teclazo" ] && sudo rm -rf "/Library/Application Support/Teclazo"

# El lanzador se reemplaza sólo si cambió: si es idéntico, macOS conserva el permiso.
PEDIR_PERMISO=0
if [ -d "$APP" ] && cmp -s "build/Macanudo.app/Contents/MacOS/macanudo" "$APP/Contents/MacOS/macanudo" \
   && cmp -s "build/Macanudo.app/Contents/Info.plist" "$APP/Contents/Info.plist"; then
  echo "→ Lanzador sin cambios: se conserva el permiso de Accesibilidad."
else
  echo "→ Instalando ${APP}…"
  rm -rf "$APP" && cp -R "build/Macanudo.app" "$APP"
  PEDIR_PERMISO=1
fi

cat > "$AGENTE" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$ID</string>
  <key>ProgramArguments</key><array><string>$APP/Contents/MacOS/macanudo</string></array>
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
  echo "activá «Macanudo». Si ya figuraba de una instalación anterior, sacalo con «−» y volvé a"
  echo "activarlo cuando reaparezca. Registro: $LOG"
  open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
else
  echo "Listo: Macanudo actualizado y andando. Registro: $LOG"
fi
