import Foundation

struct APIClient {
	let baseURL: URL
	let session: URLSession = .shared

	func getJSON<T: Decodable>(_ path: String, query: [URLQueryItem] = []) async throws -> T {
		var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
		if !query.isEmpty { components.queryItems = query }
		guard let url = components.url else { throw URLError(.badURL) }
		let (data, response) = try await session.data(from: url)
		guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
			throw URLError(.badServerResponse)
		}
		return try JSONDecoder().decode(T.self, from: data)
	}

	func postJSON<T: Encodable, U: Decodable>(_ path: String, body: T) async throws -> U {
		var request = URLRequest(url: baseURL.appendingPathComponent(path))
		request.httpMethod = "POST"
		request.setValue("application/json", forHTTPHeaderField: "Content-Type")
		request.httpBody = try JSONEncoder().encode(body)
		let (data, response) = try await session.data(for: request)
		guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
			throw URLError(.badServerResponse)
		}
		return try JSONDecoder().decode(U.self, from: data)
	}
}





