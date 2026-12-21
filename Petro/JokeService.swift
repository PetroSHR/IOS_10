import Foundation

struct JokeService {
    private let baseURL = URL(string: "https://api.chucknorris.io")!

    func fetchRandomJoke(category: String? = nil) async throws -> Joke {
        var components = URLComponents(
            url: baseURL.appendingPathComponent("jokes/random"),
            resolvingAgainstBaseURL: false
        )!

        if let category {
            components.queryItems = [URLQueryItem(name: "category", value: category)]
        }

        guard let url = components.url else {
            throw URLError(.badURL)
        }

        let (data, response) = try await URLSession.shared.data(from: url)
        try validate(response)
        return try JSONDecoder().decode(Joke.self, from: data)
    }

    func fetchCategories() async throws -> [String] {
        let url = baseURL.appendingPathComponent("jokes/categories")
        let (data, response) = try await URLSession.shared.data(from: url)
        try validate(response)
        return try JSONDecoder().decode([String].self, from: data)
    }

    private func validate(_ response: URLResponse) throws {
        guard let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }
}
