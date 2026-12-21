import XCTest
@testable import Petro

final class PetroTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var temporaryDirectory: URL!

    override func setUpWithError() throws {
        try super.setUpWithError()

        suiteName = "PetroTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)

        temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(suiteName, isDirectory: true)
        try FileManager.default.createDirectory(
            at: temporaryDirectory,
            withIntermediateDirectories: true
        )
    }

    override func tearDownWithError() throws {
        defaults.removePersistentDomain(forName: suiteName)
        try? FileManager.default.removeItem(at: temporaryDirectory)
        try super.tearDownWithError()
    }

    @MainActor
    func testSettingsUseDefaultsAndPersistChanges() {
        let settings = AppSettingsStore(defaults: defaults)

        XCTAssertEqual(settings.accent, .orange)
        XCTAssertEqual(settings.textSize, .medium)
        XCTAssertEqual(settings.language, .ukrainian)

        settings.accent = .blue
        settings.textSize = .large
        settings.language = .english

        XCTAssertEqual(defaults.string(forKey: "chuckFactsAccent"), "blue")
        XCTAssertEqual(defaults.string(forKey: "chuckFactsTextSize"), "large")
        XCTAssertEqual(defaults.string(forKey: AppLanguage.defaultsKey), "en")
    }

    @MainActor
    func testSettingsRestoreSavedValues() {
        defaults.set("green", forKey: "chuckFactsAccent")
        defaults.set("small", forKey: "chuckFactsTextSize")
        defaults.set("en", forKey: AppLanguage.defaultsKey)

        let settings = AppSettingsStore(defaults: defaults)

        XCTAssertEqual(settings.accent, .green)
        XCTAssertEqual(settings.textSize, .small)
        XCTAssertEqual(settings.language, .english)
    }

    @MainActor
    func testSettingsFallBackForUnknownStoredValues() {
        defaults.set("purple", forKey: "chuckFactsAccent")
        defaults.set("huge", forKey: "chuckFactsTextSize")
        defaults.set("fr", forKey: AppLanguage.defaultsKey)

        let settings = AppSettingsStore(defaults: defaults)

        XCTAssertEqual(settings.accent, .orange)
        XCTAssertEqual(settings.textSize, .medium)
        XCTAssertEqual(settings.language, .ukrainian)
    }

    func testLanguageAndTextSizeOptionsExposeExpectedValues() {
        XCTAssertEqual(AppLanguage.ukrainian.id, "uk")
        XCTAssertEqual(AppLanguage.ukrainian.title, "Українська")
        XCTAssertEqual(AppLanguage.english.id, "en")
        XCTAssertEqual(AppLanguage.english.title, "English")

        XCTAssertEqual(AppTextSize.small.pointSize, 17)
        XCTAssertEqual(AppTextSize.medium.pointSize, 21)
        XCTAssertEqual(AppTextSize.large.pointSize, 25)
    }

    @MainActor
    func testFavoritesTogglePersistsAndReloadsJoke() {
        let store = FavoritesStore(storageURL: favoritesURL)
        let joke = sampleJoke

        XCTAssertTrue(store.jokes.isEmpty)
        XCTAssertFalse(store.contains(joke))

        store.toggle(joke)

        XCTAssertTrue(store.contains(joke))
        XCTAssertEqual(store.jokes, [joke])
        XCTAssertNil(store.persistenceError)

        let restoredStore = FavoritesStore(storageURL: favoritesURL)
        XCTAssertEqual(restoredStore.jokes, [joke])

        restoredStore.toggle(joke)
        XCTAssertFalse(restoredStore.contains(joke))
        XCTAssertTrue(FavoritesStore(storageURL: favoritesURL).jokes.isEmpty)
    }

    @MainActor
    func testFavoritesRemoveDeletesStoredJoke() {
        let store = FavoritesStore(storageURL: favoritesURL)
        let joke = sampleJoke
        store.toggle(joke)

        store.remove(joke)

        XCTAssertTrue(store.jokes.isEmpty)
        XCTAssertFalse(store.contains(joke))
        XCTAssertTrue(FavoritesStore(storageURL: favoritesURL).jokes.isEmpty)
    }

    @MainActor
    func testFavoritesReportsMalformedFile() throws {
        try Data("not json".utf8).write(to: favoritesURL)

        let store = FavoritesStore(storageURL: favoritesURL)

        XCTAssertTrue(store.jokes.isEmpty)
        XCTAssertEqual(
            store.persistenceError,
            "Не вдалося прочитати збережені факти."
        )
    }

    @MainActor
    func testFavoritesReportsWriteFailure() {
        let missingDirectoryURL = temporaryDirectory
            .appendingPathComponent("missing", isDirectory: true)
            .appendingPathComponent("favorite-jokes.json")
        let store = FavoritesStore(storageURL: missingDirectoryURL)

        store.toggle(sampleJoke)

        XCTAssertNotNil(store.persistenceError)
    }

    private var favoritesURL: URL {
        temporaryDirectory.appendingPathComponent("favorite-jokes.json")
    }

    private var sampleJoke: Joke {
        Joke(
            categories: ["dev"],
            createdAt: "2024-01-01T00:00:00.000Z",
            iconURL: "https://example.com/icon.png",
            id: "unit-test-joke",
            updatedAt: "2024-01-01T00:00:00.000Z",
            url: "https://example.com/joke",
            value: "A test fact."
        )
    }
}
