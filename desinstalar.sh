#!/bin/bash
# Quita Teclazo. Al detenerse, Control+Espacio vuelve a cambiar de idioma del teclado.
set -uo pipefail
ID="ar.contablix.teclazo"
launchctl bootout "gui/$(id -u)/$ID" 2>/dev/null
rm -f "$HOME/Library/LaunchAgents/$ID.plist"
rm -rf "$HOME/Applications/Teclazo.app" "$HOME/Library/Application Support/Teclazo"
sudo rm -rf "/Library/Application Support/Teclazo"
echo "Teclazo quitado. Para borrar también su permiso: Configuración del Sistema → Privacidad y"
echo "seguridad → Accesibilidad → «Teclazo» → «−»."
