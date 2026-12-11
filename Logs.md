# Logs.md — Historial de desarrollo y soluciones

Registro técnico de la construcción y depuración de **KeepActive**.

## Sesión inicial — Implementación y empaquetado
- **Entorno detectado:** macOS (`arm64-apple-macosx27.2.0`), Apple Swift `6.4.2`, Command Line Tools (sin `Xcode.app`).
- **Estructura creada:** `Package.swift`, `Support/Info.plist` (`LSUIElement = true`), `Support/KeepActive.entitlements` (`com.apple.security.app-sandbox = false`).
- **Assets generados:**
  - Icono squircle nativo (`16x16` a `1024x1024`) mediante `scripts/generate_assets.swift` + `iconutil` (`Support/AppIcon.icns` y `Support/Assets.xcassets/AppIcon.appiconset`).
  - Efectos de sonido (`activate.wav`, `deactivate.wav`, `error.wav`) generados con `scripts/generate_sounds.py`.

## Incidencias resueltas

### 1. Error `SwiftUIMacros.StateMacro not found`
- **Problema:** Al ejecutar `swift build`, `MenuBarPopoverView.swift` falló porque `@State` requiere `SwiftUIMacros`, ausente en Command Line Tools sin Xcode.
- **Solución:** Se reemplazó `@State private var uiRefreshTimer` por `Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()` con `.onReceive(...)`.
- **Verificación:** `swift build` completó en `3,02 s` y `./scripts/build_app.sh` en `19,51 s`.

### 2. Desplazamiento vertical en `MenuBarExtra(.window)` y ventana vacía centrada
- **Problema:** `MenuBarExtra` con `.menuBarExtraStyle(.window)` dejaba espacio vacío arriba cuando cambiaba la altura de tarjetas condicionales. Al migrar inicialmente a `NSStatusItem` manteniendo `Settings { EmptyView() }` en `@main App`, apareció una ventana vacía centrada al abrir la app.
- **Solución:** Se eliminó el ciclo de vida `SwiftUI.App` y se creó `Sources/KeepActive/main.swift` con `NSApplication.shared` + `AppDelegate`, `NSStatusItem`, `NSPopover` y `NSHostingController` con `sizingOptions = [.preferredContentSize]`.
- **Verificación:** `./scripts/build_app.sh` completó en `1,97 s` y `codesign --verify --deep --strict dist/KeepActive.app` pasó sin errores.

### 3. Permiso de Accesibilidad tras recompilación *ad-hoc*
- **Problema:** El botón de Ajustes abría Preferencias del Sistema sin invocar `AXIsProcessTrustedWithOptions`, y cada recompilación *ad-hoc* (`codesign --sign -`) cambiaba el CDHash invalidando el permiso previo en TCC.
- **Solución:** Se añadió `accessibilityManager.requestPrompt()` al activar sin permiso y al pulsar **Solicitar y abrir Ajustes**, además de documentar `tccutil reset Accessibility com.keepactive.app`.

### 4. Repositorio GitHub
- **Acción:** Inicialización de Git en rama `main`, creación de `README.md`, `.gitignore`, `Agents.md`, `Logs.md`, `skills/macos-menubar-app/SKILL.md` y `artifacts/macos_menubar_app_lessons.md`, y enlace con `https://github.com/diegoeguz90/keep-active-MacOS.git`.
