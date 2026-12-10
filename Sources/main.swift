// Excel-Mac-Keys — atajos de Excel para Windows en Excel para Mac.
// App de barra de menú (sin ícono en el Dock). Los atajos rigen SÓLO mientras Excel está al
// frente; en cualquier otra app el teclado queda como está.
//  1. El punto del teclado numérico escribe «,» (separador decimal de es-AR y otros).
//  2. Control+Espacio llega a Excel (selecciona la columna): mientras Excel está al frente se
//     apaga el atajo de macOS «fuente de entrada anterior» (atajo simbólico 60) y al salir de
//     Excel, o al cerrar la app, vuelve como estaba. Si el usuario lo apagó en Configuración,
//     no se toca.
//  3. Cmd+1…9 y Cmd+0 aprietan el botón 1…10 de la barra de herramientas de acceso rápido, como
//     Alt+número en Windows. La barra se lee en el momento: si se reordena, el número la sigue.
//     Se cuentan los botones entre «Autoguardado» y «Personalizar barra…» (los fijos no).
//     Cmd+1 deja de abrir «Formato de celdas»: sigue disponible con Control+1.
// Permiso necesario: Privacidad y seguridad → Accesibilidad. Se abre sola al iniciar sesión
// (ítem de inicio de macOS), desactivable desde su menú.
import AppKit
import ApplicationServices
import ServiceManagement

let kTeclaPuntoNumerico: Int64 = 65   // kVK_ANSI_KeypadDecimal
let kTeclaComa: Int64 = 43            // kVK_ANSI_Comma («,» en los teclados latinos y US)
let appsExcel: Set<String> = ["com.microsoft.Excel"]
let kURLAyuda = URL(string: "https://github.com/frangramirez/excel-mac-keys#readme")!

// La app del frente se cachea por notificación: el callback del tap tiene que ser instantáneo.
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

func devolverAtajo() {
  CGSSetSymbolicHotKeyEnabled(kAtajoFuenteAnterior, atajoActivoEnConfiguracion())
}

// --- Cmd+número → barra de acceso rápido -----------------------------------------------------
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

// --- Tap de teclado: punto numérico → coma y Cmd+número -------------------------------------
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
  return true
}

// --- App de barra de menú --------------------------------------------------------------------
final class Delegado: NSObject, NSApplicationDelegate, NSMenuDelegate {
  private var item: NSStatusItem!
  private var reintento: Timer?
  private var senales: [DispatchSourceSignal] = []

  func applicationDidFinishLaunching(_ nota: Notification) {
    if corriendoSinInstalar() { return }

    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.button?.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "Excel-Mac-Keys")
    let menu = NSMenu()
    menu.delegate = self
    item.menu = menu

    // Primera vez: se anota para abrirse sola al iniciar sesión.
    let defaults = UserDefaults.standard
    if !defaults.bool(forKey: "inicioConfigurado") {
      try? SMAppService.mainApp.register()
      defaults.set(true, forKey: "inicioConfigurado")
    }

    aplicarAtajoSegunApp(appAlFrente)
    NSWorkspace.shared.notificationCenter.addObserver(
      forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
    ) { nota in
      let app = nota.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
      appAlFrente = app?.bundleIdentifier ?? ""
      aplicarAtajoSegunApp(appAlFrente)
    }

    // Cierre por señal (apagado, `kill`): el atajo vuelve a como lo tenía el usuario.
    for sig in [SIGTERM, SIGINT, SIGHUP] {
      signal(sig, SIG_IGN)
      let fuente = DispatchSource.makeSignalSource(signal: sig, queue: .main)
      fuente.setEventHandler { NSApp.terminate(nil) }
      fuente.resume()
      senales.append(fuente)
    }

    if !crearTap() {
      _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
      reintento = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] t in
        if crearTap() { t.invalidate(); self?.reintento = nil; self?.actualizarIcono() }
      }
    }
    actualizarIcono()
  }

  func applicationWillTerminate(_ nota: Notification) { devolverAtajo() }

  /// Abierta desde el DMG o sin mover a Aplicaciones: el inicio automático apuntaría a una
  /// ubicación que desaparece. Se pide moverla y se cierra.
  private func corriendoSinInstalar() -> Bool {
    let ruta = Bundle.main.bundlePath
    guard ruta.hasPrefix("/Volumes/") || ruta.contains("/AppTranslocation/") else { return false }
    NSApp.activate(ignoringOtherApps: true)
    let alerta = NSAlert()
    alerta.messageText = "Primero arrastrá Excel-Mac-Keys a Aplicaciones"
    alerta.informativeText = "Después abrila desde la carpeta Aplicaciones."
    alerta.runModal()
    NSApp.terminate(nil)
    return true
  }

  private func actualizarIcono() {
    let activo = tap != nil
    item.button?.image = NSImage(systemSymbolName: activo ? "keyboard" : "keyboard.badge.exclamationmark",
                                 accessibilityDescription: "Excel-Mac-Keys")
    item.button?.toolTip = activo ? "Excel-Mac-Keys: activo" : "Excel-Mac-Keys: falta el permiso de Accesibilidad"
  }

  // El menú se arma cada vez que se abre, con el estado del momento.
  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()
    let estado = NSMenuItem(title: tap != nil ? "Activo en Excel" : "Falta el permiso de Accesibilidad",
                            action: nil, keyEquivalent: "")
    estado.isEnabled = false
    menu.addItem(estado)
    if tap == nil {
      menu.addItem(NSMenuItem(title: "Dar permiso…", action: #selector(abrirAccesibilidad), keyEquivalent: ""))
    }
    menu.addItem(.separator())
    let inicio = NSMenuItem(title: "Abrir al iniciar sesión", action: #selector(alternarInicio), keyEquivalent: "")
    inicio.state = SMAppService.mainApp.status == .enabled ? .on : .off
    menu.addItem(inicio)
    menu.addItem(NSMenuItem(title: "Cómo se usa…", action: #selector(abrirAyuda), keyEquivalent: ""))
    menu.addItem(.separator())
    menu.addItem(NSMenuItem(title: "Salir de Excel-Mac-Keys", action: #selector(salir), keyEquivalent: "q"))
    for i in menu.items where i.action != nil { i.target = self }
  }

  @objc private func abrirAccesibilidad() {
    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
  }

  @objc private func alternarInicio() {
    if SMAppService.mainApp.status == .enabled {
      try? SMAppService.mainApp.unregister()
    } else {
      try? SMAppService.mainApp.register()
    }
  }

  @objc private func abrirAyuda() { NSWorkspace.shared.open(kURLAyuda) }
  @objc private func salir() { NSApp.terminate(nil) }
}

let app = NSApplication.shared
let delegado = Delegado()
app.delegate = delegado
app.setActivationPolicy(.accessory)
app.run()
