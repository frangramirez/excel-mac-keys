// Excel-Mac-Keys — atajos de Excel para Windows en Excel para Mac.
// Rigen SÓLO mientras Excel está al frente; en cualquier otra app el teclado queda como está.
//  1. El punto del teclado numérico escribe «,» (separador decimal de es-AR y otros).
//  2. Control+Espacio llega a Excel (selecciona la columna): mientras Excel está al frente se
//     apaga el atajo de macOS «fuente de entrada anterior» (atajo simbólico 60) y al salir de
//     Excel vuelve como estaba. Si el usuario lo apagó en Configuración, no se toca.
//  3. Cmd+1…9 y Cmd+0 aprietan el botón 1…10 de la barra de herramientas de acceso rápido, como
//     Alt+número en Windows. La barra se lee en el momento: si se reordena, el número la sigue.
//     Se cuentan los botones entre «Autoguardado» y «Personalizar barra…» (los fijos no).
//     Cmd+1 deja de abrir «Formato de celdas»: sigue disponible con Control+1.
// Permiso necesario: Privacidad y seguridad → Accesibilidad.
// Si falta, NO se cierra (evita el bucle de relanzamientos de launchd): pide el permiso
// una vez y reintenta cada 5 s dentro del mismo proceso.
import AppKit
import ApplicationServices
setvbuf(stdout, nil, _IOLBF, 0)

let kTeclaPuntoNumerico: Int64 = 65   // kVK_ANSI_KeypadDecimal
let kTeclaComa: Int64 = 43            // kVK_ANSI_Comma («,» en los teclados latinos y US)
let appsExcel: Set<String> = ["com.microsoft.Excel"]

// La app del frente se cachea por notificación (más abajo): el callback del tap tiene que ser instantáneo.
var appAlFrente = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""

// --- Control+Espacio para Excel -------------------------------------------------------------
// API privada de WindowServer (la misma que usa AltTab para Cmd+Tab). El cambio vive sólo en la
// sesión: no escribe en las preferencias del usuario.
@_silgen_name("CGSSetSymbolicHotKeyEnabled") @discardableResult
func CGSSetSymbolicHotKeyEnabled(_ atajo: Int, _ activo: Bool) -> Int32
@_silgen_name("CGSIsSymbolicHotKeyEnabled")
func CGSIsSymbolicHotKeyEnabled(_ atajo: Int) -> Bool

let kAtajoFuenteAnterior = 60   // Control+Espacio: «Seleccionar la fuente de entrada anterior»

/// Lo que eligió el usuario en Configuración (sin entrada = activo, el valor de fábrica).
func atajoActivoEnConfiguracion() -> Bool {
  let todos = UserDefaults(suiteName: "com.apple.symbolichotkeys")?
    .dictionary(forKey: "AppleSymbolicHotKeys")
  let entrada = todos?[String(kAtajoFuenteAnterior)] as? [String: Any]
  return (entrada?["enabled"] as? Bool) ?? true
}

func aplicarAtajoSegunApp(_ bundle: String) {
  let quiereActivo = atajoActivoEnConfiguracion() && !appsExcel.contains(bundle)
  if CGSIsSymbolicHotKeyEnabled(kAtajoFuenteAnterior) != quiereActivo {
    CGSSetSymbolicHotKeyEnabled(kAtajoFuenteAnterior, quiereActivo)
  }
}

aplicarAtajoSegunApp(appAlFrente)
NSWorkspace.shared.notificationCenter.addObserver(
  forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
) { nota in
  let app = nota.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
  appAlFrente = app?.bundleIdentifier ?? ""
  aplicarAtajoSegunApp(appAlFrente)
}

// Al detener el agente (launchctl manda SIGTERM) el atajo vuelve a como lo tenía el usuario.
var senales: [DispatchSourceSignal] = []
for sig in [SIGTERM, SIGINT, SIGHUP] {
  signal(sig, SIG_IGN)
  let fuente = DispatchSource.makeSignalSource(signal: sig, queue: .main)
  fuente.setEventHandler {
    CGSSetSymbolicHotKeyEnabled(kAtajoFuenteAnterior, atajoActivoEnConfiguracion())
    exit(0)
  }
  fuente.resume()
  senales.append(fuente)
}

// --- Cmd+número → barra de acceso rápido -----------------------------------------------
// Teclas de la fila de números (kVK_ANSI_1…kVK_ANSI_0) → posición en la barra (0 = décimo).
let kPosicionPorTecla: [Int64: Int] = [18: 0, 19: 1, 20: 2, 21: 3, 23: 4,
                                       22: 5, 26: 6, 28: 7, 25: 8, 29: 9]
let kModificadores: CGEventFlags = [.maskCommand, .maskControl, .maskAlternate, .maskShift]

func atributo<T>(_ el: AXUIElement, _ nombre: String) -> T? {
  var valor: CFTypeRef?
  guard AXUIElementCopyAttributeValue(el, nombre as CFString, &valor) == .success else { return nil }
  return valor as? T
}

/// Botones elegidos por el usuario en la barra de acceso rápido, en orden.
func botonesAccesoRapido(pid: pid_t) -> [AXUIElement] {
  let app = AXUIElementCreateApplication(pid)
  guard let ventana: AXUIElement = atributo(app, kAXFocusedWindowAttribute),
        let hijos: [AXUIElement] = atributo(ventana, kAXChildrenAttribute),
        let barra = hijos.first(where: { (atributo($0, kAXRoleAttribute) as String?) == "AXToolbar" }),
        let grupos: [AXUIElement] = atributo(barra, kAXChildrenAttribute),
        let grupo = grupos.first,
        let items: [AXUIElement] = atributo(grupo, kAXChildrenAttribute) else { return [] }
  var botones: [AXUIElement] = []
  for item in items {
    let titulo: String = atributo(item, kAXTitleAttribute) ?? ""
    if titulo.hasPrefix("Personalizar") || titulo.hasPrefix("Customize") { break }
    if titulo == "Autoguardado" || titulo == "AutoSave" { continue }
    let rol: String = atributo(item, kAXRoleAttribute) ?? ""
    if ["AXButton", "AXCheckBox", "AXMenuButton", "AXPopUpButton"].contains(rol) { botones.append(item) }
  }
  return botones
}

func apretarBotonAccesoRapido(_ posicion: Int) {
  guard let excel = NSWorkspace.shared.frontmostApplication,
        appsExcel.contains(excel.bundleIdentifier ?? "") else { return }
  let botones = botonesAccesoRapido(pid: excel.processIdentifier)
  guard posicion < botones.count else { NSSound.beep(); return }
  AXUIElementPerformAction(botones[posicion], kAXPressAction as CFString)
}

// --- Tap de teclado: punto numérico → coma y Cmd+número -----------------------------------
var tap: CFMachPort?

let callback: CGEventTapCallBack = { _, tipo, evento, _ in
  if tipo == .tapDisabledByTimeout || tipo == .tapDisabledByUserInput {
    if let t = tap { CGEvent.tapEnable(tap: t, enable: true) }
    return Unmanaged.passUnretained(evento)
  }
  guard tipo == .keyDown || tipo == .keyUp, appsExcel.contains(appAlFrente) else {
    return Unmanaged.passUnretained(evento)
  }
  let tecla = evento.getIntegerValueField(.keyboardEventKeycode)
  // Cmd solo + número: se traga la tecla y el botón se aprieta fuera del callback (rápido).
  if let posicion = kPosicionPorTecla[tecla],
     evento.flags.intersection(kModificadores) == .maskCommand {
    if tipo == .keyDown && evento.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
      DispatchQueue.main.async { apretarBotonAccesoRapido(posicion) }
    }
    return nil
  }
  guard tecla == kTeclaPuntoNumerico else {
    return Unmanaged.passUnretained(evento)
  }
  evento.setIntegerValueField(.keyboardEventKeycode, value: kTeclaComa)
  evento.flags.remove(.maskNumericPad)
  var coma: [UniChar] = [0x2C]
  evento.keyboardSetUnicodeString(stringLength: 1, unicodeString: &coma)
  return Unmanaged.passUnretained(evento)
}

func crearTap() -> Bool {
  let mascara = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
  guard let t = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                  options: .defaultTap, eventsOfInterest: CGEventMask(mascara),
                                  callback: callback, userInfo: nil) else { return false }
  tap = t
  let fuente = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, t, 0)
  CFRunLoopAddSource(CFRunLoopGetMain(), fuente, .commonModes)
  CGEvent.tapEnable(tap: t, enable: true)
  print("excel-mac-keys: activo en Excel: coma numérica, Control+Espacio y Cmd+número")
  return true
}

if !crearTap() {
  print("excel-mac-keys: falta permiso de Accesibilidad; reintento cada 5 s")
  _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
  Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { timer in
    if crearTap() { timer.invalidate() }
  }
}
RunLoop.main.run()
