#!/bin/bash
# Quita Excel-Mac-Keys. Al detenerse, Control+Espacio vuelve a cambiar de idioma del teclado.
set -uo pipefail
ID="ar.contablix.excel-mac-keys"
launchctl bootout "gui/$(id -u)/$ID" 2>/dev/null
rm -f "$HOME/Library/LaunchAgents/$ID.plist"
rm -rf "$HOME/Applications/Excel-Mac-Keys.app"
sudo rm -rf "/Library/Application Support/Excel-Mac-Keys"
echo "Excel-Mac-Keys quitado. Para borrar también su permiso: Configuración del Sistema → Privacidad y"
echo "seguridad → Accesibilidad → «Excel-Mac-Keys» → «−»."
