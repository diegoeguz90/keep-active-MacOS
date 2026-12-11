---
name: macos-menubar-app
description: Guía práctica para construir, empaquetar y depurar aplicaciones nativas de barra de menú en macOS usando Swift, SwiftUI, AppKit y SwiftPM (sin depender de Xcode.app).
---

# macOS Menu Bar App (Swift + SwiftPM sin Xcode)

Usa esta skill cuando necesites crear o mantener una app `LSUIElement` en macOS compilada con `swift build` y empaquetada en un bundle `.app` mediante script.

## Reglas de arquitectura

1. **Punto de entrada puro de AppKit (`main.swift`)**
   - Evita `@main struct MyApp: App` con `MenuBarExtra(.window)` (puede desplazar la UI verticalmente cuando cambia la altura dinámica) o `Settings { EmptyView() }` (puede abrir una ventana vacía centrada).
   - Usa `main.swift` con `NSApplication.shared` + `AppDelegate`, `NSStatusItem` y `NSPopover`.
   - Configura `NSHostingController(rootView: ...)` con `hostingController.sizingOptions = [.preferredContentSize]` para que el popover ajuste su altura exacta automáticamente.

2. **Compatibilidad con Command Line Tools (sin Xcode)**
   - Si no está instalado `Xcode.app`, `@State` falla con `SwiftUIMacros.StateMacro not found`.
   - Usa `ObservableObject` (`@ObservedObject`) y `Combine` (`Timer.publish` + `.onReceive`) en lugar de `@State`.

3. **Carga de recursos en `.app` + SwiftPM**
   - Copia los recursos (`.wav`, `.icns`, etc.) dentro de `Contents/Resources/` en el script de build.
   - Resuelve primero con `Bundle.main.url(...)` y usa `Bundle.module` solo cuando `!Bundle.main.bundlePath.hasSuffix(".app")`.

4. **Permisos de Accesibilidad (`CGEvent`) y firma *ad-hoc***
   - Desactiva App Sandbox en entitlements (`com.apple.security.app-sandbox = false`) para poder publicar eventos `CGEvent`.
   - Verifica `AXIsProcessTrusted()` y solicita el diálogo del sistema con `AXIsProcessTrustedWithOptions` (`AXTrustedCheckOptionPrompt: true`).
   - Recuerda que `codesign --sign -` cambia el CDHash en cada build; tras recompilar, ejecuta `tccutil reset Accessibility <bundle-id>` antes de volver a conceder el permiso.

## Checklist de empaquetado (`build_app.sh`)
1. Generar `.icns` con `iconutil -c icns` a partir de tamaños `16x16` hasta `512x512@2x` (`1024x1024`).
2. Compilar binario con `swift build -c release`.
3. Ensamblar `Contents/MacOS/<App>`, `Contents/Info.plist` (`LSUIElement = true`), `Contents/PkgInfo` (`APPL????`) y `Contents/Resources/`.
4. Firmar con `codesign --force --deep --sign - --entitlements <file>.entitlements <App>.app` y validar con `codesign --verify --deep --strict`.
