import Combine
import Foundation

@MainActor
final class FavoritesStore: ObservableObject {
    @Published private(set) var jokes: [Joke] = []
    @Published private(set) var persistenceError: String?

    private let fileManager: FileManager
    private let storageURL: URL?

    init(fileManager: FileManager = .default, storageURL: URL? = nil) {
        self.fileManager = fileManager
        if let storageURL {
            self.storageURL = storageURL
        } else {
            do {
                let documentsURL = try fileManager.url(
                    for: .documentDirectory,
                    in: .userDomainMask,
                    appropriateFor: nil,
                    create: true
                )
                self.storageURL = documentsURL.appendingPathComponent(
                    "favorite-jokes.json"
                )
            } catch {
                self.storageURL = nil
                self.persistenceError = "Не вдалося підготувати локальне сховище фактів."
            }
        }
        load()
    }

    func contains(_ joke: Joke) -> Bool {
        jokes.contains { $0.id == joke.id }
    }

    func toggle(_ joke: Joke) {
        if contains(joke) {
            jokes.removeAll { $0.id == joke.id }
        } else {
            jokes.insert(joke, at: 0)
        }
        save()
    }

    func remove(_ joke: Joke) {
        jokes.removeAll { $0.id == joke.id }
        save()
    }

    private func load() {
        guard let storageURL, fileManager.fileExists(atPath: storageURL.path) else {
            return
        }

        do {
            let data = try Data(contentsOf: storageURL)
            jokes = try JSONDecoder().decode([Joke].self, from: data)
        } catch {
            persistenceError = "Не вдалося прочитати збережені факти."
        }
    }

    private func save() {
        guard let storageURL else {
            persistenceError = "Не вдалося зберегти факти у файл."
            return
        }

        do {
            let data = try JSONEncoder().encode(jokes)
            try data.write(to: storageURL, options: .atomic)
            persistenceError = nil
        } catch {
            persistenceError = "Не вдалося зберегти факти у файл."
        }
    }
}
