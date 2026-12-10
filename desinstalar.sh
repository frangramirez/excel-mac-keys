#!/bin/bash
# Quita Excel Teclas. Al detenerse, Control+Espacio vuelve a cambiar de idioma del teclado.
set -uo pipefail
ID="ar.contablix.excel-teclas"
launchctl bootout "gui/$(id -u)/$ID" 2>/dev/null
rm -f "$HOME/Library/LaunchAgents/$ID.plist"
rm -rf "$HOME/Applications/Excel Teclas.app"
tccutil reset Accessibility "$ID" >/dev/null 2>&1
echo "Excel Teclas quitado."
