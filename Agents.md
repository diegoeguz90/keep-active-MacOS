# Agents.md — KeepActive (macOS)

Guía de contexto y reglas para agentes que trabajen en este repositorio.

## Descripción del proyecto
**KeepActive** es una aplicación nativa de barra de menú para macOS (`LSUIElement = true`, macOS 13+) escrita en Swift, SwiftUI y AppKit. Mantiene la sesión activa mediante micro-eventos `CGEvent` (solo cuando la inactividad real supera el umbral configurado) y una aserción de energía `IOPMAssertionCreateWithName`.

## Estructura del código
- `Sources/KeepActive/main.swift`: Punto de entrada AppKit (`NSApplication.shared` + `AppDelegate`).
- `Sources/KeepActive/KeepActiveApp.swift`: `AppDelegate` con `NSStatusItem`, `NSPopover` y `NSHostingController` (`sizingOptions = [.preferredContentSize]`).
- `Sources/KeepActive/Views/MenuBarPopoverView.swift`: Interfaz SwiftUI del popover.
- `Sources/KeepActive/Services/ActivityManager.swift`: Sondeo de inactividad (`CGEventSource.secondsSinceLastEventType`), simulación `CGEvent` y aserción `IOPMAssertion`.
- `Sources/KeepActive/Services/SoundManager.swift`: Reproducción de sonidos `.wav` con `NSSound` y persistencia en `UserDefaults`.
- `Sources/KeepActive/Services/AccessibilityManager.swift`: Comprobación `AXIsProcessTrusted()`, prompt `AXIsProcessTrustedWithOptions` y apertura de Ajustes de Accesibilidad.
- `Sources/KeepActive/Services/LaunchAtLoginManager.swift`: Registro de inicio automático con `SMAppService.mainApp`.
- `Support/Info.plist` y `Support/KeepActive.entitlements`: Configuración de bundle (`LSUIElement`, `CFBundleIconFile`) y `com.apple.security.app-sandbox = false`.
- `scripts/build_app.sh`: Genera assets, compila en release y empaqueta/firma `dist/KeepActive.app`.

## Comandos de compilación y verificación
- Compilación rápida: `swift build`
- Empaquetado `.app`: `./scripts/build_app.sh`
- Verificar firma: `codesign --verify --deep --strict dist/KeepActive.app`
- Reiniciar permiso TCC tras recompilar con firma *ad-hoc*: `tccutil reset Accessibility com.keepactive.app`

## Reglas técnicas importantes (SwiftPM sin Xcode)
1. **No usar `@State` en vistas SwiftUI** si el entorno compila solo con Command Line Tools (falla con `SwiftUIMacros.StateMacro not found`). Usar `ObservableObject` o `Timer.publish` + `.onReceive`.
2. **No usar `MenuBarExtra(.window)` ni `Settings { EmptyView() }`**: usar `main.swift` + `NSStatusItem` + `NSPopover` para evitar desplazamientos verticales o ventanas vacías centradas.
3. **Resolver recursos desde `Bundle.main` antes que `Bundle.module`** dentro de `.app` para evitar `fatalError` en tiempo de ejecución.
4. **Habilidades y artefactos:** Consultar la skill `macos-menubar-app` del plugin global `agente-dev-swift` y `artifacts/macos_menubar_app_lessons.md`.
