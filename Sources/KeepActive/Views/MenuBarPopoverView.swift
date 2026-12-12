import AppKit
import Combine
import SwiftUI

struct MenuBarPopoverView: View {
    @ObservedObject var activityManager: ActivityManager
    @ObservedObject var soundManager: SoundManager
    @ObservedObject var accessibilityManager: AccessibilityManager
    @ObservedObject var launchAtLoginManager: LaunchAtLoginManager
    @ObservedObject var notificationManager: NotificationManager

    private let uiRefreshPublisher = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .medium
        formatter.dateStyle = .none
        return formatter
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerSection

            if !accessibilityManager.isTrusted || activityManager.permissionMissing {
                accessibilityWarningCard
            }

            Divider()

            statusSection

            Divider()

            settingsSection

            Divider()

            footerSection
        }
        .padding(14)
        .frame(width: 300)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            accessibilityManager.refreshStatus()
            launchAtLoginManager.refreshStatus()
            notificationManager.refreshStatus()
            activityManager.refreshIdleTime()
        }
        .onReceive(uiRefreshPublisher) { _ in
            activityManager.refreshIdleTime()
        }
    }

    private var headerSection: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(activityManager.isActive ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.12))
                    .frame(width: 34, height: 34)

                Image(systemName: activityManager.isActive ? "bolt.fill" : "bolt.slash")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(activityManager.isActive ? Color.accentColor : Color.secondary)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("KeepActive")
                    .font(.headline)

                HStack(spacing: 5) {
                    Circle()
                        .fill(activityManager.isActive ? Color.green : Color.secondary.opacity(0.6))
                        .frame(width: 7, height: 7)

                    Text(activityManager.isActive ? "Activo" : "Pausado")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { activityManager.isActive },
                set: { newValue in
                    if newValue {
                        activityManager.start()
                    } else {
                        activityManager.stop()
                    }
                }
            ))
            .toggleStyle(.switch)
            .labelsHidden()
        }
    }

    private var accessibilityWarningCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                    .font(.system(size: 14))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Permiso de Accesibilidad necesario")
                        .font(.caption.weight(.semibold))

                    Text("Activa KeepActive en Privacidad y seguridad > Accesibilidad para simular micro-actividad.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(spacing: 8) {
                Button {
                    accessibilityManager.requestPrompt()
                    accessibilityManager.openSystemSettings()
                } label: {
                    Label("Solicitar y abrir Ajustes", systemImage: "gear")
                        .font(.caption.weight(.medium))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button {
                    accessibilityManager.refreshStatus()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Comprobar permiso nuevamente")
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.orange.opacity(0.10))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.orange.opacity(0.30), lineWidth: 1)
        )
    }

    private var statusSection: some View {
        VStack(spacing: 6) {
            HStack {
                Label("Inactividad actual", systemImage: "hourglass")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(formatDuration(activityManager.currentIdleSeconds))
                    .font(.caption.monospacedDigit().weight(.medium))
            }

            HStack {
                Label("Última simulación", systemImage: "cursorarrow.motionlines")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if let lastDate = activityManager.lastSimulationDate {
                    Text("\(Self.timeFormatter.string(from: lastDate)) (\(activityManager.simulationCount))")
                        .font(.caption.monospacedDigit().weight(.medium))
                } else {
                    Text("Ninguna aún")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }

            HStack {
                Label("Pantalla", systemImage: "display")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if activityManager.isActive {
                    Text(activityManager.hasPowerAssertion ? "Reposo bloqueado" : "Sin aserción")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(activityManager.hasPowerAssertion ? .green : .orange)
                } else {
                    Text("Normal")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Umbral de inactividad")
                    .font(.subheadline)
                Spacer()
                Picker("", selection: $activityManager.selectedInterval) {
                    ForEach(ActivityInterval.allCases) { interval in
                        Text(interval.label).tag(interval)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(width: 96)
            }

            Toggle(isOn: $soundManager.isEnabled) {
                Label("Efectos de sonido", systemImage: soundManager.isEnabled ? "speaker.wave.2" : "speaker.slash")
                    .font(.subheadline)
            }
            .toggleStyle(.switch)
            .controlSize(.small)

            VStack(alignment: .leading, spacing: 3) {
                Toggle(isOn: $notificationManager.isEnabled) {
                    Label("Notificaciones", systemImage: notificationManager.isEnabled ? "bell" : "bell.slash")
                        .font(.subheadline)
                }
                .toggleStyle(.switch)
                .controlSize(.small)

                if notificationManager.isEnabled && notificationManager.authorizationStatus == .denied {
                    HStack(spacing: 4) {
                        Text("Permiso denegado en el sistema.")
                            .font(.caption2)
                            .foregroundStyle(.orange)

                        Button("Abrir Ajustes") {
                            notificationManager.openSystemSettings()
                        }
                        .font(.caption2.weight(.medium))
                        .buttonStyle(.link)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Toggle(isOn: Binding(
                    get: { launchAtLoginManager.isEnabled },
                    set: { launchAtLoginManager.setEnabled($0) }
                )) {
                    Label("Iniciar al encender el Mac", systemImage: "power")
                        .font(.subheadline)
                }
                .toggleStyle(.switch)
                .controlSize(.small)

                if let error = launchAtLoginManager.lastError {
                    Text(error)
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }
        }
    }

    private var footerSection: some View {
        HStack {
            Text("v1.0.0")
                .font(.caption2)
                .foregroundStyle(.tertiary)

            Spacer()

            Button(role: .destructive) {
                activityManager.shutdown()
                NSApplication.shared.terminate(nil)
            } label: {
                Label("Salir", systemImage: "power.circle")
                    .font(.subheadline)
            }
            .buttonStyle(.borderless)
            .keyboardShortcut("q", modifiers: .command)
        }
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.down)))
        if total < 60 {
            return "\(total) s"
        }
        let mins = total / 60
        let secs = total % 60
        return String(format: "%dm %02ds", mins, secs)
    }
}
