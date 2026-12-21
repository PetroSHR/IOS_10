import Combine
import Foundation

@MainActor
final class JokeViewModel: ObservableObject {
    private let service = JokeService()

    @Published private(set) var joke: Joke?
    @Published private(set) var categories: [String] = []
    @Published var selectedCategory = "Усі категорії"
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    func loadJoke() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let category = selectedCategory == "Усі категорії" ? nil : selectedCategory

        do {
            joke = try await service.fetchRandomJoke(category: category)
        } catch {
            errorMessage = "Не вдалося отримати жарт. Перевірте інтернет і спробуйте ще раз."
        }
    }

    func loadCategories() async {
        do {
            categories = try await service.fetchCategories()
        } catch {
            errorMessage = "Не вдалося завантажити категорії."
        }
    }
}
