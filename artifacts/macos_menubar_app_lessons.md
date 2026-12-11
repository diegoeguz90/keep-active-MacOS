# Guía de Soluciones: Apps Nativa de Barra de Menú en macOS (Swift + SwiftPM)

Documento de referencia con los problemas encontrados y sus soluciones verificadas al construir **KeepActive** (app `LSUIElement` en Swift/SwiftUI compilada con SwiftPM y empaquetada en `.app` sin Xcode).

---

## 1. Error de macros SwiftUI (`SwiftUIMacros.StateMacro` not found)

### Síntoma
Al compilar con `swift build` usando únicamente **Command Line Tools** (sin Xcode.app instalado), falla la compilación de vistas que usan `@State`:
```text
error: external macro implementation type 'SwiftUIMacros.StateMacro' could not be found for macro 'State()'; plugin for module 'SwiftUIMacros' not found
```

### Causa
En toolchains recientes de macOS, el plugin de macros `SwiftUIMacros` viene incluido dentro de `Xcode.app`, no en `/Library/Developer/CommandLineTools`.

### Solución
Evitar `@State` en las vistas SwiftUI compiladas con SwiftPM puro y mover el estado o temporizadores a:
- `@ObservedObject` / `ObservableObject` (`@Published`), o
- Publicadores de `Combine` como `Timer.publish(...).autoconnect()` con `.onReceive(...)`.

---

## 2. Desplazamiento vertical del popover y ventana vacía en el centro

### Síntoma A: El contenido del popover se desplaza hacia abajo
Al usar `MenuBarExtra` con `.menuBarExtraStyle(.window)`, cuando aparece o desaparece un bloque condicional (por ejemplo, una tarjeta de aviso), el popover conserva la altura anterior y SwiftUI centra el contenido verticalmente dejando un hueco arriba.

### Síntoma B: Ventana vacía en el centro al reemplazar `MenuBarExtra` por `Settings { EmptyView() }`
Si se mantiene `@main struct MyApp: App` con `Settings { EmptyView() }` para usar `NSStatusItem` desde `AppDelegate`, SwiftUI puede abrir una ventana vacía centrada al iniciar o activar la app.

### Solución definitiva
Usar un punto de entrada puro de AppKit con `main.swift` + `AppDelegate` + `NSStatusItem` + `NSPopover`:

```swift
// main.swift
import AppKit

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.run()
}
```

```swift
// En AppDelegate
let hostingController = NSHostingController(rootView: rootView)
hostingController.sizingOptions = [.preferredContentSize]

let popover = NSPopover()
popover.behavior = .transient
popover.animates = true
popover.contentViewController = hostingController
```

> `hostingController.sizingOptions = [.preferredContentSize]` (macOS 13+) obliga a `NSPopover` a recalcular su tamaño exacto cada vez que cambia el contenido de SwiftUI, eliminando cualquier salto o desplazamiento vertical.

---

## 3. Permiso de Accesibilidad (`AXIsProcessTrusted`) y firma *ad-hoc*

### Síntoma
1. Al pulsar un botón que solo abre `x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility`, macOS no registra automáticamente la app en la lista ni muestra el diálogo de *"controlar este ordenador"*.
2. Tras recompilar el `.app`, macOS deja de reconocer el permiso concedido previamente.

### Causas
- Para que macOS registre la app y muestre el prompt nativo, hay que invocar `AXIsProcessTrustedWithOptions` con `AXTrustedCheckOptionPrompt: true`.
- Cuando se firma con firma *ad-hoc* (`codesign --sign -`), cada compilación genera un **CDHash** distinto. macOS TCC identifica los binarios *ad-hoc* por ese hash, por lo que una nueva compilación invalida el permiso anterior.

### Solución
1. Llamar a `requestPrompt()` antes de abrir Ajustes del Sistema:
   ```swift
   let key = "AXTrustedCheckOptionPrompt" as CFString
   let options = [key: true] as CFDictionary
   _ = AXIsProcessTrustedWithOptions(options)
   ```
2. Tras generar una nueva build *ad-hoc*, limpiar el registro anterior antes de volver a conceder el permiso:
   ```bash
   tccutil reset Accessibility com.tuempresa.tuapp
   ```
3. Para evitar que se invalide entre compilaciones en un proyecto definitivo, firmar con un certificado estable de **Apple Development** en lugar de `-`.

---

## 4. Recursos (`.wav`, `.icns`) en un `.app` compilado con SwiftPM

### Síntoma
Llamar directamente a `Bundle.module` dentro de un `.app` empaquetado manualmente puede lanzar `fatalError("could not load resource bundle")` si el `.bundle` auxiliar no está en la raíz del `.app` (lo cual además rompe `codesign --strict` si se coloca fuera de `Contents/Resources/`).

### Solución
1. Copiar los sonidos/recursos en `Contents/Resources/Sounds/` desde el script de empaquetado (`build_app.sh`).
2. En el código Swift, resolver primero desde `Bundle.main` y usar `Bundle.module` únicamente cuando **no** se ejecuta desde un `.app`:
   ```swift
   let mainURL = Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Sounds")
   let url = mainURL ?? (Bundle.main.bundlePath.hasSuffix(".app") ? nil : Bundle.module.url(forResource: name, withExtension: "wav", subdirectory: "Sounds"))
   ```
