<p align="center"><img src="docs/portada.jpg" alt="Macanudo — los atajos de Excel para Windows, en tu Mac" width="100%"></p>

# Macanudo

> *Macanudo* (rioplatense): bueno, de primera. «Un tipo macanudo» es ese compañero que siempre te
> da una mano. Éste se la da a tu **Mac** con Excel.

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
  llegar a Excel. Macanudo apaga ese atajo de macOS sólo mientras Excel está al frente y lo devuelve
  como estaba al cambiar de app o al cerrarse. Si lo tenías apagado, no lo toca.
- **⌘ + número:** sigue tu barra de acceso rápido tal como esté en ese momento: si agregás o
  reordenás botones, el número los acompaña. No cuenta Autoguardado ni los botones fijos de la
  derecha. Si el número no tiene botón, suena el aviso de error.
- **⌘ + 1** deja de abrir «Formato de celdas» en Excel: sigue disponible con **Control + 1**.

## Instalar

Requiere macOS 13 o posterior y las herramientas de línea de comandos de Apple
(`xcode-select --install`). En la Terminal:

```bash
git clone https://github.com/frangramirez/macanudo.git && cd macanudo && ./instalar.sh
```

El instalador abre **Configuración del Sistema → Privacidad y seguridad → Accesibilidad**:
activá **Macanudo** y listo. El instalador pide la contraseña de administrador para un paso
(ver «Seguridad» más abajo). Arranca solo en cada inicio de sesión.

- **Actualizar:** `git pull && ./instalar.sh`. No vuelve a pedir el permiso: Macanudo ocupa una
  sola entrada en Accesibilidad y la conserva entre versiones.
- **Quitar:** `./desinstalar.sh`.
- **Registro:** `~/Library/Logs/macanudo.log`.

## Cómo funciona por dentro

- Dos piezas: `Macanudo.app` es un lanzador mínimo ([`Lanzador/lanzador.c`](Lanzador/lanzador.c))
  que tiene el permiso de Accesibilidad y arranca el motor como proceso hijo; macOS le atribuye
  al lanzador lo que hace el motor. Como el lanzador casi nunca cambia, actualizar el motor no
  invalida el permiso.
- Seguridad: el motor hereda ese permiso, así que vive en `/Library/Application Support/Macanudo`
  con dueño root (el instalador pide la contraseña de administrador para copiarlo). El lanzador
  se niega a arrancar un motor que otro programa pueda haber reemplazado, le arma el entorno de
  cero y ambos van firmados con *hardened runtime*, que ignora inyecciones vía `DYLD_*`.
- Un *event tap* de teclado (por eso pide Accesibilidad) cambia el punto numérico por coma y
  captura ⌘ + número cuando Excel está al frente.
- ⌘ + número busca los botones de la barra de acceso rápido en la ventana de Excel con la API de
  accesibilidad de macOS y aprieta el que corresponde, como un clic.
- Control + Espacio se libera con `CGSSetSymbolicHotKeyEnabled`, una API privada de macOS (la
  misma que usan utilidades como AltTab). El cambio vive sólo en la sesión: no modifica tus
  preferencias guardadas. Al ser privada, una actualización de macOS podría romperla.
- Probado con Excel para Mac en español; el reconocimiento de la barra también contempla los
  nombres en inglés («AutoSave», «Customize…»).

Los atajos están en [`Sources/main.swift`](Sources/main.swift). La portada y la explicación
se arman desde [`docs/fuentes/`](docs/fuentes/) (fondo generado con Nano Banana; textos y teclas
en HTML).

---

**English:** Windows-style Excel shortcuts for Excel on Mac — the numpad decimal key types a
comma, Control+Space selects the column, ⌘+1…9/0 press Quick Access Toolbar buttons (like
Alt+1…9 on Windows). Active only while Excel is frontmost. Install with the command above and
enable «Macanudo» under Privacy & Security → Accessibility.

## Licencia

MIT
