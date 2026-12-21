import SwiftUI
import UIKit

struct SettingsView: View {
    @ObservedObject var settings: AppSettingsStore
    @ObservedObject var notifications: NotificationManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            Form {
                Section("Мова застосунку") {
                    Picker("Мова застосунку", selection: $settings.language) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(language.title).tag(language)
                        }
                    }
                    .accessibilityIdentifier("appLanguagePicker")
                }

                Section("Колір елементів") {
                    Picker("Акцентний колір", selection: $settings.accent) {
                        ForEach(AppAccent.allCases) { accent in
                            Label(accent.title, systemImage: "circle.fill")
                                .tag(accent)
                                .foregroundStyle(accent.color)
                        }
                    }
                }

                Section("Розмір тексту факту") {
                    Picker("Розмір шрифту", selection: $settings.textSize) {
                        ForEach(AppTextSize.allCases) { size in
                            Text(size.title).tag(size)
                        }
                    }
                    .pickerStyle(.segmented)

                    Text("Приклад тексту факту")
                        .font(.system(size: settings.textSize.pointSize))
                        .foregroundStyle(settings.accent.color)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 8)
                }

                Section("Локальні сповіщення") {
                    Text(notifications.permissionDescription)
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    Picker("Інтервал", selection: $notifications.intervalMinutes) {
                        ForEach(NotificationManager.intervalOptions, id: \.self) { minutes in
                            Text(NotificationManager.intervalTitle(for: minutes))
                                .tag(minutes)
                        }
                    }
                    .onChange(of: notifications.intervalMinutes) { _, minutes in
                        Task {
                            await notifications.updateInterval(minutes)
                        }
                    }

                    Button {
                        if notifications.isEnabled {
                            notifications.stop()
                        } else {
                            Task {
                                await notifications.requestPermissionAndStart()
                            }
                        }
                    } label: {
                        Label(
                            notifications.isEnabled
                                ? "Вимкнути нагадування"
                                : "Увімкнути нагадування",
                            systemImage: notifications.isEnabled
                                ? "bell.slash"
                                : "bell.badge"
                        )
                    }

                    if notifications.permissionStatus == .denied {
                        Button("Відкрити налаштування iPhone") {
                            guard let url = URL(string: UIApplication.openSettingsURLString) else {
                                return
                            }
                            openURL(url)
                        }
                    }

                    if let message = notifications.message {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Text("Параметри вигляду застосовуються одразу та зберігаються для наступного запуску.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .tint(settings.accent.color)
            .navigationTitle("Налаштування")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Готово") { dismiss() }
                }
            }
            .task {
                await notifications.refreshPermissionStatus()
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                Task {
                    await notifications.refreshPermissionStatus()
                }
            }
        }
    }
}
