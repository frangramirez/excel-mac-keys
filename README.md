# Excel Teclas

Atajos de **Excel para Windows** en **Excel para Mac**. Un programa chico, sin dependencias, que
corre en segundo plano y sólo actúa mientras Excel está al frente: en cualquier otra app el
teclado queda exactamente como estaba.

| Tecla en Excel para Mac | Qué hace | Equivalente en Windows |
|---|---|---|
| **Punto del teclado numérico** | Escribe **coma** decimal | Teclado numérico con configuración regional es-AR |
| **Control + Espacio** | Selecciona la **columna** entera | Ctrl + Espacio |
| **Cmd + 1 … 9, Cmd + 0** | Aprieta el botón 1…10 de la **barra de herramientas de acceso rápido** | Alt + 1 … 9 |

- **Control + Espacio:** macOS usa esa combinación para cambiar de idioma del teclado y no la deja
  llegar a Excel. Excel Teclas apaga ese atajo de macOS sólo mientras Excel está al frente y lo
  devuelve como estaba al cambiar de app o al cerrarse. Si lo tenías apagado, no lo toca.
- **Cmd + número:** sigue a tu barra de acceso rápido tal como esté en ese momento: si agregás o
  reordenás botones, el número los acompaña. No cuenta Autoguardado ni los botones fijos de la
  derecha. Si el número no tiene botón, suena el aviso de error.
- **Cmd + 1** deja de abrir «Formato de celdas» en Excel: sigue disponible con **Control + 1**.

## Instalar

Requiere macOS 13 o posterior y las herramientas de línea de comandos de Apple
(`xcode-select --install`).

```bash
git clone https://github.com/frangramirez/excel-teclas.git
cd excel-teclas
./instalar.sh
```

Después, en **Configuración del Sistema → Privacidad y seguridad → Accesibilidad**, activá
**Excel Teclas** (el instalador abre ese panel). Arranca solo en cada inicio de sesión.

Para actualizar: `git pull && ./instalar.sh` y volver a activar el permiso.
Para quitarlo: `./desinstalar.sh`.

## Cómo funciona

- Un *event tap* de teclado (necesita el permiso de Accesibilidad) cambia el punto numérico por
  coma y captura Cmd + número.
- Cmd + número busca los botones de la barra de acceso rápido de la ventana de Excel con la API de
  accesibilidad de macOS y aprieta el que corresponde, como un clic.
- Control + Espacio se libera con `CGSSetSymbolicHotKeyEnabled`, una API privada de macOS (la
  misma que usan utilidades como AltTab). El cambio vive sólo en la sesión: no modifica tus
  preferencias guardadas.

Registro: `~/Library/Logs/excel-teclas.log`. Probado con Excel para Mac en español e inglés
(el reconocimiento de la barra usa los nombres «Autoguardado / AutoSave» y
«Personalizar… / Customize…»).

---

**English:** Windows-style Excel shortcuts for Excel on Mac — numpad decimal key types a comma,
Control+Space selects the column, Cmd+1…9/0 press Quick Access Toolbar buttons (like Alt+1…9 on
Windows). Active only while Excel is frontmost. Install with `./instalar.sh` and grant
Accessibility permission to «Excel Teclas».

## Licencia

MIT
