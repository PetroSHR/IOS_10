import SwiftUI
import MessageUI

struct ContentView: View {
    @StateObject private var viewModel = JokeViewModel()
    @StateObject private var favorites = FavoritesStore()
    @StateObject private var settings = AppSettingsStore()
    @StateObject private var notifications = NotificationManager()
    @State private var activeSheet: AppSheet?
    @State private var isShowingMailUnavailable = false

    var body: some View {
        ZStack {
            Color(red: 0.08, green: 0.08, blue: 0.12)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 24) {
                        header
                        jokeCard

                        if let error = viewModel.errorMessage ?? favorites.persistenceError {
                            Text(error)
                                .foregroundStyle(.red)
                                .font(.footnote)
                                .multilineTextAlignment(.center)
                                .accessibilityIdentifier("errorMessage")
                        }

                        Button {
                            Task { await viewModel.loadJoke() }
                        } label: {
                            Label("Новий факт", systemImage: "arrow.clockwise")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(settings.accent.color)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .disabled(viewModel.isLoading)
                        .accessibilityIdentifier("newJokeButton")

                        HStack(spacing: 12) {
                            Button {
                                activeSheet = .calendar
                            } label: {
                                Label("Додати до календаря", systemImage: "calendar.badge.plus")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(settings.accent.color)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.white.opacity(0.08))
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            .accessibilityIdentifier("addToCalendarButton")

                            Button {
                                if MFMailComposeViewController.canSendMail() {
                                    activeSheet = .mail
                                } else {
                                    isShowingMailUnavailable = true
                                }
                            } label: {
                                Label("Надіслати email", systemImage: "envelope")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(settings.accent.color)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.white.opacity(0.08))
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            .accessibilityIdentifier("sendFactEmailButton")
                        }
                        .disabled(viewModel.joke == nil || viewModel.isLoading)

                        HStack(spacing: 12) {
                            Button {
                                activeSheet = .favorites
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "heart")
                                    Text("Обране")
                                    Text(favorites.jokes.count, format: .number)
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(settings.accent.color)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.white.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            .accessibilityIdentifier("favoritesButton")

                            Button {
                                activeSheet = .settings
                            } label: {
                                Label("Налаштування", systemImage: "gearshape")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(settings.accent.color)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.white.opacity(0.08))
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            .accessibilityIdentifier("settingsButton")
                        }

                        categoryPicker
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .padding(.bottom, 20)
                }

                Text("Powered by Chuck Norris API")
                    .font(.caption)
                    .foregroundStyle(.gray)
                    .padding(.vertical, 10)
            }
        }
        .task {
            await viewModel.loadCategories()
            await viewModel.loadJoke()
            await notifications.restoreSchedule()
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .favorites:
                FavoritesView(favorites: favorites)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            case .settings:
                SettingsView(settings: settings, notifications: notifications)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            case .calendar:
                if let joke = viewModel.joke {
                    CalendarReminderSheet(joke: joke)
                        .presentationDetents([.medium, .large])
                        .presentationDragIndicator(.visible)
                }
            case .mail:
                if let joke = viewModel.joke {
                    FactMailComposer(content: FactEmailContent(joke: joke)) { _ in
                        activeSheet = nil
                    }
                    .ignoresSafeArea()
                }
            }
        }
        .alert(
            AppLanguage.localized("Електронна пошта"),
            isPresented: $isShowingMailUnavailable
        ) {
            Button(AppLanguage.localized("Гаразд"), role: .cancel) {}
        } message: {
            Text(AppLanguage.localized("Налаштуйте пошту, щоб надіслати факт."))
        }
        .environment(\.locale, settings.language.locale)
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text("Chuck Norris Facts")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundStyle(.white)
            Text("Випадкові факти про легенду")
                .font(.subheadline)
                .foregroundStyle(.gray)
        }
        .accessibilityElement(children: .combine)
    }

    private var jokeCard: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "quote.opening")
                    .font(.system(size: 30))
                    .foregroundStyle(settings.accent.color)

                Spacer()

                if let joke = viewModel.joke {
                    Button {
                        favorites.toggle(joke)
                    } label: {
                        Image(systemName: favorites.contains(joke) ? "heart.fill" : "heart")
                            .font(.title2)
                            .foregroundStyle(settings.accent.color)
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .accessibilityLabel(favorites.contains(joke) ? "Видалити з обраного" : "Додати до обраного")
                    .accessibilityIdentifier("favoriteToggleButton")
                }
            }

            if viewModel.isLoading {
                ProgressView()
                    .tint(settings.accent.color)
                    .accessibilityLabel("Завантаження факту")
            } else if let joke = viewModel.joke {
                Text(joke.value)
                    .font(.system(size: settings.textSize.pointSize))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
            } else {
                Text("Натисніть кнопку, щоб отримати жарт")
                    .foregroundStyle(.gray)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 200)
        .padding(24)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var categoryPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Категорія жартів")
                .font(.headline)
                .foregroundStyle(.white)

            Picker("Категорія", selection: $viewModel.selectedCategory) {
                Text("Усі категорії")
                    .tag(JokeViewModel.allCategoriesKey)

                ForEach(viewModel.categories, id: \.self) { category in
                    Text(category.capitalized)
                        .tag(category)
                }
            }
            .pickerStyle(.menu)
            .tint(settings.accent.color)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .disabled(viewModel.isLoading)
            .onChange(of: viewModel.selectedCategory) { _, _ in
                Task { await viewModel.loadJoke() }
            }
        }
    }
}

private enum AppSheet: String, Identifiable {
    case favorites
    case settings
    case calendar
    case mail

    var id: String { rawValue }
}

private struct FavoritesView: View {
    @ObservedObject var favorites: FavoritesStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if favorites.jokes.isEmpty {
                    ContentUnavailableView(
                        "Поки немає обраного",
                        systemImage: "heart",
                        description: Text("Збережені факти з'являться тут.")
                    )
                } else {
                    List {
                        ForEach(favorites.jokes) { joke in
                            Text(joke.value)
                                .font(.body)
                                .padding(.vertical, 6)
                                .swipeActions {
                                    Button(role: .destructive) {
                                        favorites.remove(joke)
                                    } label: {
                                        Label("Видалити", systemImage: "trash")
                                    }
                                }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Обране")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Готово") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    ContentView()
}

