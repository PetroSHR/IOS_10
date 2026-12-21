import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettingsStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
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

                Section {
                    Text("Вибрані параметри зберігаються автоматично та застосовуються під час наступного запуску.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Налаштування")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Готово") { dismiss() }
                }
            }
        }
    }
}
