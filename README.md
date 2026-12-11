# KeepActive

Aplicación nativa para macOS (Swift + SwiftUI + AppKit) que se ejecuta en segundo plano desde la barra de menú (`LSUIElement = YES`) para evitar que la pantalla se bloquee y que aplicaciones como Microsoft Teams o Slack marquen al usuario como **Ausente**.

## Características

- **Barra de menú en segundo plano:** Usa `NSStatusItem` + `NSPopover` (sin icono en el Dock ni en `Cmd+Tab`) con icono dinámico (`bolt.circle.fill` / `bolt.circle`).
- **Simulación inteligente de actividad:** Consulta `CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .null)` y solo inyecta un micro-movimiento `CGEvent` (`+1 px` y regreso inmediato) cuando la inactividad supera el umbral configurado (`30s`, `45s`, `60s`, `120s`).
- **Bloqueo de reposo de pantalla:** Mantiene una aserción `IOPMAssertionCreateWithName` (`kIOPMAssertionTypePreventUserIdleDisplaySleep`) mientras está activo y la libera al apagar o salir.
- **Permisos de Accesibilidad:** Verifica `AXIsProcessTrusted()`, lanza el prompt del sistema (`AXIsProcessTrustedWithOptions`) y abre Ajustes del Sistema > Privacidad y seguridad > Accesibilidad.
- **Efectos de sonido y arranque:** Sonidos `.wav` propios (`activate.wav`, `deactivate.wav`, `error.wav`) configurables en `UserDefaults` y soporte de inicio con el Mac mediante `SMAppService.mainApp`.

## Compilar y empaquetar

```bash
./scripts/build_app.sh
```

El script genera el icono (`AppIcon.icns` y `Assets.xcassets/AppIcon.appiconset`), los efectos `.wav`, compila el binario en modo `release` con `swift build -c release`, ensambla `dist/KeepActive.app` y lo firma en modo *ad-hoc* con `Support/KeepActive.entitlements` (`com.apple.security.app-sandbox = false`).

## Uso inicial y verificación

1. Abrir la app:
   ```bash
   open dist/KeepActive.app
   ```
2. Si recompilaste una versión previa con firma *ad-hoc*, limpia la entrada anterior de TCC antes de conceder el permiso:
   ```bash
   tccutil reset Accessibility com.keepactive.app
   ```
3. Concede permiso en **Ajustes del Sistema > Privacidad y seguridad > Accesibilidad**.
4. Verifica que `HIDIdleTime` se reinicia cuando supera el umbral:
   ```bash
   while true; do ioreg -c IOHIDSystem | awk '/HIDIdleTime/ {print $NF / 1000000000 " s"; exit}'; sleep 2; done
   ```
