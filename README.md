<p align="center"><img src="docs/portada.jpg" alt="Excel-Mac-Keys — los atajos de Excel para Windows, en tu Mac" width="100%"></p>

<p align="center"><a href="https://github.com/frangramirez/excel-mac-keys/releases/latest/download/Excel-Mac-Keys.dmg"><img src="docs/boton-descargar.png" alt="Descargar Excel-Mac-Keys para Mac" width="340"></a><br><sub>macOS 13 o posterior · Apple Silicon e Intel · <a href="#instalar">cómo se instala</a></sub></p>

# Excel-Mac-Keys

**Los atajos de Excel para Windows, en Excel para Mac.** Un programa chico y sin dependencias que
corre en segundo plano y actúa **sólo mientras Excel está al frente**: en cualquier otra app el
teclado queda exactamente como estaba.

<p align="center"><img src="docs/explicacion.jpg" alt="Cómo funciona: el punto numérico escribe coma, control + espacio selecciona la columna, cmd + número aprieta la barra de acceso rápido" width="100%"></p>

| Tecla en Excel para Mac | Qué hace | En Windows era |
|---|---|---|
| **Punto del teclado numérico** | Escribe **coma** decimal | El pad numérico con configuración regional en español |
| **Control + Espacio** | Selecciona la **columna** entera | Ctrl + Espacio |
| **⌘ + 1 … 9, ⌘ + 0** | Aprieta el botón 1…10 de la **barra de herramientas de acceso rápido** | Alt + 1 … 9 |

- **Control + Espacio:** macOS usa esa combinación para cambiar el idioma del teclado y no la deja
  llegar a Excel. Excel-Mac-Keys apaga ese atajo de macOS sólo mientras Excel está al frente y lo devuelve
  como estaba al cambiar de app o al cerrarse. Si lo tenías apagado, no lo toca.
- **⌘ + número:** sigue tu barra de acceso rápido tal como esté en ese momento: si agregás o
  reordenás botones, el número los acompaña. No cuenta Autoguardado ni los botones fijos de la
  derecha. Si el número no tiene botón, suena el aviso de error.
- **⌘ + 1** deja de abrir «Formato de celdas» en Excel: sigue disponible con **Control + 1**.

## Instalar

<p align="center"><a href="https://github.com/frangramirez/excel-mac-keys/releases/latest/download/Excel-Mac-Keys.dmg"><img src="docs/boton-descargar.png" alt="Descargar Excel-Mac-Keys para Mac" width="340"></a><br><sub>macOS 13 o posterior · Apple Silicon e Intel</sub></p>

1. Descargá **[Excel-Mac-Keys.dmg](https://github.com/frangramirez/excel-mac-keys/releases/latest/download/Excel-Mac-Keys.dmg)**.
2. Abrilo y **arrastrá Excel-Mac-Keys a Aplicaciones**.
3. Abrí la app desde Aplicaciones. La primera vez macOS avisa que no puede verificar al
   desarrollador (la app es gratuita y no pasó por la verificación paga de Apple): andá a
   **Configuración del Sistema → Privacidad y seguridad**, bajá hasta el final y tocá
   **«Abrir igualmente»**.
4. Activá **Excel-Mac-Keys** en **Privacidad y seguridad → Accesibilidad**.

Listo: aparece un ícono de teclado en la barra de menú y desde ahí ves si está activa. Se abre
sola cada vez que iniciás sesión (se puede apagar desde su menú). Requiere macOS 13 o posterior;
anda en Apple Silicon y en Intel.

- **Actualizar:** descargá el DMG nuevo y reemplazá la app. macOS vuelve a pedir el permiso de
  Accesibilidad: si la entrada ya figuraba, sacala con «−» y activala cuando reaparezca.
- **Quitar:** menú de la app → «Salir de Excel-Mac-Keys», arrastrá la app a la Papelera y borrá su
  entrada de Accesibilidad. Al cerrarse, Control + Espacio vuelve a cambiar el idioma del teclado.

## Cómo funciona por dentro

- Es una app de barra de menú (sin ícono en el Dock), un solo archivo de código:
  [`Sources/main.swift`](Sources/main.swift).
- Un *event tap* de teclado (por eso pide Accesibilidad) cambia el punto numérico por coma y
  captura ⌘ + número cuando Excel está al frente.
- ⌘ + número busca los botones de la barra de acceso rápido en la ventana de Excel con la API de
  accesibilidad de macOS y aprieta el que corresponde, como un clic.
- Control + Espacio se libera con `CGSSetSymbolicHotKeyEnabled`, una API privada de macOS (la
  misma que usan utilidades como AltTab). El cambio vive sólo en la sesión: no modifica tus
  preferencias guardadas. Al ser privada, una actualización de macOS podría romperla.
- La app va firmada con *hardened runtime* (ignora inyecciones vía `DYLD_*`) y todo su código
  está dentro del paquete sellado por la firma: si alguien la modifica, macOS le quita el permiso.
- Probado con Excel para Mac en español; el reconocimiento de la barra también contempla los
  nombres en inglés («AutoSave», «Customize…»).

### Armar el DMG desde el código

```bash
git clone https://github.com/frangramirez/excel-mac-keys.git && cd excel-mac-keys && ./crear-dmg.sh
```

Queda en `build/Excel-Mac-Keys.dmg`. Requiere las herramientas de línea de comandos de Apple
(`xcode-select --install`). La portada, la explicación, el ícono y el fondo del instalador se
arman desde [`docs/fuentes/`](docs/fuentes/) (imágenes de base generadas con Nano Banana; textos
y teclas en HTML).

---

**English:** Windows-style Excel shortcuts for Excel on Mac — the numpad decimal key types a
comma, Control+Space selects the column, ⌘+1…9/0 press Quick Access Toolbar buttons (like
Alt+1…9 on Windows). Active only while Excel is frontmost. Download the DMG, drag the app to
Applications, open it (Privacy & Security → «Open Anyway» the first time) and enable
«Excel-Mac-Keys» under Privacy & Security → Accessibility.

## Licencia

MIT
