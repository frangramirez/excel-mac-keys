#!/bin/bash
# Quita Macanudo. Al detenerse, Control+Espacio vuelve a cambiar de idioma del teclado.
set -uo pipefail
ID="ar.contablix.macanudo"
launchctl bootout "gui/$(id -u)/$ID" 2>/dev/null
rm -f "$HOME/Library/LaunchAgents/$ID.plist"
rm -rf "$HOME/Applications/Macanudo.app"
sudo rm -rf "/Library/Application Support/Macanudo"
echo "Macanudo quitado. Para borrar también su permiso: Configuración del Sistema → Privacidad y"
echo "seguridad → Accesibilidad → «Macanudo» → «−»."
