import EventKit
import Foundation
import MessageUI
import SwiftUI

struct FactEmailContent {
    let subject: String
    let body: String

    init(joke: Joke) {
        subject = AppLanguage.localized("Факт про Чака Норріса")

        let category = joke.categories.isEmpty
            ? AppLanguage.localized("Усі категорії")
            : joke.categories.joined(separator: ", ")

        // Include the API fact, its category, and creation time in the message body.
        body = [
            AppLanguage.localized("Факт з API Chuck Norris:"),
            joke.value,
            "",
            "\(AppLanguage.localized("Категорія")): \(category)",
            "\(AppLanguage.localized("Створено")): \(joke.createdAt)",
            AppLanguage.localized("Джерело: Chuck Norris API")
        ].joined(separator: "\n")
    }
}

@MainActor
final class FactCalendarService {
    private let eventStore: EKEventStore

    init(eventStore: EKEventStore = EKEventStore()) {
        self.eventStore = eventStore
    }

    func addReminder(for joke: Joke, at date: Date) async throws {
        let status = EKEventStore.authorizationStatus(for: .event)

        // Write-only access is enough to create an event and does not expose the user's calendar.
        if status != .writeOnly && status != .fullAccess {
            guard status == .notDetermined else {
                throw FactCalendarError.permissionDenied
            }

            let granted = try await eventStore.requestWriteOnlyAccessToEvents()
            guard granted else {
                throw FactCalendarError.permissionDenied
            }
        }

        guard let calendar = eventStore.defaultCalendarForNewEvents else {
            throw FactCalendarError.calendarUnavailable
        }

        let event = EKEvent(eventStore: eventStore)
        event.calendar = calendar
        event.title = AppLanguage.localized("Факт про Чака Норріса")
        event.startDate = date
        event.endDate = date.addingTimeInterval(30 * 60)

        let category = joke.categories.isEmpty
            ? AppLanguage.localized("Усі категорії")
            : joke.categories.joined(separator: ", ")
        event.notes = [
            joke.value,
            "",
            "\(AppLanguage.localized("Категорія")): \(category)"
        ].joined(separator: "\n")

        do {
            try eventStore.save(event, span: .thisEvent)
        } catch {
            throw FactCalendarError.saveFailed
        }
    }
}

private enum FactCalendarError: LocalizedError {
    case permissionDenied
    case calendarUnavailable
    case saveFailed

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            AppLanguage.localized("Не надано доступ до календаря.")
        case .calendarUnavailable:
            AppLanguage.localized("Немає доступного календаря для запису.")
        case .saveFailed:
            AppLanguage.localized("Не вдалося додати факт до календаря.")
        }
    }
}

struct CalendarReminderSheet: View {
    let joke: Joke

    @Environment(\.dismiss) private var dismiss
    @State private var eventDate = Date().addingTimeInterval(60 * 60)
    @State private var service = FactCalendarService()
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var isShowingError = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Факт для події") {
                    Text(joke.value)
                        .font(.body)
                }

                Section("Час нагадування") {
                    DatePicker(
                        "Дата й час",
                        selection: $eventDate,
                        in: Date()...,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                }

                Section {
                    Text("Факт буде додано до календаря як подію з нагадуванням.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Button {
                    saveReminder()
                } label: {
                    if isSaving {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Label("Додати до календаря", systemImage: "calendar.badge.plus")
                            .frame(maxWidth: .infinity)
                    }
                }
                .disabled(isSaving)
            }
            .navigationTitle("Нагадування про факт")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Готово") { dismiss() }
                }
            }
            .alert(
                AppLanguage.localized("Календар"),
                isPresented: $isShowingError
            ) {
                Button(AppLanguage.localized("Гаразд"), role: .cancel) {}
            } message: {
                Text(
                    errorMessage
                        ?? AppLanguage.localized("Не вдалося додати факт до календаря.")
                )
            }
        }
    }

    private func saveReminder() {
        isSaving = true

        Task {
            do {
                try await service.addReminder(for: joke, at: eventDate)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isShowingError = true
            }
            isSaving = false
        }
    }
}

struct FactMailComposer: UIViewControllerRepresentable {
    let content: FactEmailContent
    let onFinish: (MFMailComposeResult) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let composer = MFMailComposeViewController()
        composer.mailComposeDelegate = context.coordinator
        composer.setSubject(content.subject)
        composer.setMessageBody(content.body, isHTML: false)
        return composer
    }

    func updateUIViewController(
        _ uiViewController: MFMailComposeViewController,
        context: Context
    ) {}

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        private let onFinish: (MFMailComposeResult) -> Void

        init(onFinish: @escaping (MFMailComposeResult) -> Void) {
            self.onFinish = onFinish
        }

        func mailComposeController(
            _ controller: MFMailComposeViewController,
            didFinishWith result: MFMailComposeResult,
            error: Error?
        ) {
            onFinish(result)
            controller.dismiss(animated: true)
        }
    }
}
