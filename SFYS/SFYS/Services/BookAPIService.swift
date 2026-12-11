import Foundation

class BookAPIService: ObservableObject {
    static let shared = BookAPIService()
    
    private let baseURL = "https://gutendex.com"
    private let session = URLSession.shared
    
    private init() {}
    
    // MARK: - Gutendex API Models
    
    struct GutendexResponse: Codable {
        let count: Int
        let next: String?
        let previous: String?
        let results: [GutendexBook]
    }
    
    struct GutendexBook: Codable {
        let id: Int
        let title: String
        let authors: [GutendexAuthor]
        let subjects: [String]
        let bookshelves: [String]
        let languages: [String]
        let copyright: Bool?
        let mediaType: String
        let formats: [String: String]
        let downloadCount: Int
        
        enum CodingKeys: String, CodingKey {
            case id, title, authors, subjects, bookshelves, languages, copyright, formats
            case mediaType = "media_type"
            case downloadCount = "download_count"
        }
    }
    
    struct GutendexAuthor: Codable {
        let name: String
        let birthYear: Int?
        let deathYear: Int?
        
        enum CodingKeys: String, CodingKey {
            case name
            case birthYear = "birth_year"
            case deathYear = "death_year"
        }
    }
    
    // MARK: - API Methods
    
    func searchBooks(query: String, page: Int = 1) async throws -> [SupabaseBook] {
        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let urlString = "\(baseURL)/books?search=\(encodedQuery)&page=\(page)"
        
        guard let url = URL(string: urlString) else {
            throw BookAPIError.invalidURL
        }
        
        // Create request with timeout
        var request = URLRequest(url: url)
        request.timeoutInterval = 10.0 // 10 second timeout
        request.cachePolicy = .returnCacheDataElseLoad
        
        do {
            let (data, _) = try await session.data(for: request)
            let response = try JSONDecoder().decode(GutendexResponse.self, from: data)
            return response.results.map { convertToSupabaseBook($0) }
        } catch {
            if let urlError = error as? URLError, urlError.code == .timedOut {
                throw BookAPIError.networkError(error)
            }
            throw error
        }
    }
    
    func fetchPopularBooks(page: Int = 1, limit: Int = 32) async throws -> [SupabaseBook] {
        let urlString = "\(baseURL)/books?page=\(page)"
        
        guard let url = URL(string: urlString) else {
            throw BookAPIError.invalidURL
        }
        
        // Create request with timeout
        var request = URLRequest(url: url)
        request.timeoutInterval = 10.0 // 10 second timeout
        request.cachePolicy = .returnCacheDataElseLoad
        
        do {
            let (data, _) = try await session.data(for: request)
            let response = try JSONDecoder().decode(GutendexResponse.self, from: data)
            return response.results.map { convertToSupabaseBook($0) }
        } catch {
            // If timeout or network error, throw a more specific error
            if let urlError = error as? URLError, urlError.code == .timedOut {
                throw BookAPIError.networkError(error)
            }
            throw error
        }
    }
    
    func fetchBooksByGenre(genre: String, page: Int = 1) async throws -> [SupabaseBook] {
        let encodedGenre = genre.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let urlString = "\(baseURL)/books?topic=\(encodedGenre)&page=\(page)"
        
        guard let url = URL(string: urlString) else {
            throw BookAPIError.invalidURL
        }
        
        let (data, _) = try await session.data(from: url)
        let response = try JSONDecoder().decode(GutendexResponse.self, from: data)
        
        return response.results.map { convertToSupabaseBook($0) }
    }
    
    func fetchBookContent(gutendexId: Int) async throws -> String {
        let urlString = "\(baseURL)/books/\(gutendexId)"
        
        guard let url = URL(string: urlString) else {
            throw BookAPIError.invalidURL
        }
        
        let (data, _) = try await session.data(from: url)
        let response = try JSONDecoder().decode(GutendexBook.self, from: data)
        
        // Try to get plain text format
        if let textURL = response.formats["text/plain; charset=utf-8"] ?? response.formats["text/plain"] {
            return try await fetchTextContent(from: textURL)
        }
        
        throw BookAPIError.noTextFormat
    }
    
    private func fetchTextContent(from urlString: String) async throws -> String {
        guard let url = URL(string: urlString) else {
            throw BookAPIError.invalidURL
        }
        
        let (data, _) = try await session.data(from: url)
        
        if let content = String(data: data, encoding: .utf8) {
            return content
        } else {
            throw BookAPIError.invalidTextEncoding
        }
    }
    
    // MARK: - Helper Methods
    
    private func convertToSupabaseBook(_ gutendexBook: GutendexBook) -> SupabaseBook {
        let author = gutendexBook.authors.first?.name ?? "Unknown Author"
        let coverUrl = gutendexBook.formats["image/jpeg"] ?? gutendexBook.formats["image/png"]
        let genre = gutendexBook.subjects.first ?? "General"
        let language = gutendexBook.languages.first ?? "en"
        
        // Generate description (synopsis) - this is different from content
        // Description is for preview/synopsis, content is the full book text
        let description = generateDescription(from: gutendexBook)
        
        // Content will be fetched separately when user opens the book
        // For now, set content to nil or a placeholder
        // The actual content will be loaded when user reads the book
        
        return SupabaseBook(
            title: gutendexBook.title,
            author: author,
            description: description, // Synopsis/description for preview
            coverUrl: coverUrl,
            content: nil, // Content will be loaded separately when reading
            genre: genre,
            language: language,
            price: 0.0,
            isFree: true,
            gutenbergId: gutendexBook.id
        )
    }
    
    // Get short summary for display in discovery
    func getShortSummary(for book: SupabaseBook) -> String {
        // If it's from Gutendex, generate short summary
        if let gutenbergId = book.gutenbergId {
            // For now, just truncate the description
            if let desc = book.description, desc.count > 150 {
                return String(desc.prefix(150)) + "..."
            }
        }
        return book.description ?? "No description available"
    }
    
    private func generateDescription(from book: GutendexBook) -> String {
        // Create a more detailed description using available metadata
        var parts: [String] = []
        
        // Author information
        if let author = book.authors.first {
            var authorInfo = author.name
            if let birthYear = author.birthYear, let deathYear = author.deathYear {
                authorInfo += " (\(birthYear)-\(deathYear))"
            } else if let birthYear = author.birthYear {
                authorInfo += " (b. \(birthYear))"
            }
            parts.append("A classic work by \(authorInfo)")
        } else {
            parts.append("A classic literary work")
        }
        
        // Title
        parts.append("\"\(book.title)\"")
        
        // Subjects/Topics
        if !book.subjects.isEmpty {
            let subjects = book.subjects.prefix(5).joined(separator: ", ")
            parts.append("explores themes of \(subjects.lowercased())")
        }
        
        // Language
        if let language = book.languages.first, language != "en" {
            parts.append("originally written in \(language.uppercased())")
        }
        
        // Download count (popularity indicator)
        if book.downloadCount > 1000 {
            let formattedCount = formatDownloadCount(book.downloadCount)
            parts.append("with over \(formattedCount) downloads")
        }
        
        parts.append("Available as a free ebook from Project Gutenberg.")
        
        return parts.joined(separator: ". ") + "."
    }
    
    private func formatDownloadCount(_ count: Int) -> String {
        if count >= 1_000_000 {
            return String(format: "%.1fM", Double(count) / 1_000_000.0)
        } else if count >= 1_000 {
            return String(format: "%.1fK", Double(count) / 1_000.0)
        }
        return "\(count)"
    }
    
    // Generate short summary (for discovery view)
    func generateShortSummary(from book: GutendexBook) -> String {
        let author = book.authors.first?.name ?? "Unknown Author"
        var summary = "\"\(book.title)\" by \(author)"
        
        if !book.subjects.isEmpty {
            let mainSubject = book.subjects.first!
            summary += " - A \(mainSubject.lowercased()) classic"
        }
        
        if book.downloadCount > 1000 {
            summary += " with \(formatDownloadCount(book.downloadCount)) downloads"
        }
        
        return summary
    }
}

// MARK: - Error Handling

enum BookAPIError: LocalizedError {
    case invalidURL
    case noTextFormat
    case invalidTextEncoding
    case networkError(Error)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .noTextFormat:
            return "No text format available for this book"
        case .invalidTextEncoding:
            return "Unable to decode book content"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        }
    }
}

// MARK: - Convenience Methods

extension BookAPIService {
    
    func getRandomFeaturedBooks(count: Int = 5) async throws -> [SupabaseBook] {
        let books = try await fetchPopularBooks(page: 1, limit: 32)
        return Array(books.shuffled().prefix(count))
    }
    
    func searchBooksWithFilters(
        query: String? = nil,
        author: String? = nil,
        language: String? = nil,
        topic: String? = nil
    ) async throws -> [SupabaseBook] {
        
        var urlComponents = URLComponents(string: "\(baseURL)/books")!
        var queryItems: [URLQueryItem] = []
        
        if let query = query, !query.isEmpty {
            queryItems.append(URLQueryItem(name: "search", value: query))
        }
        
        if let language = language, !language.isEmpty {
            queryItems.append(URLQueryItem(name: "languages", value: language))
        }
        
        if let topic = topic, !topic.isEmpty {
            queryItems.append(URLQueryItem(name: "topic", value: topic))
        }
        
        urlComponents.queryItems = queryItems.isEmpty ? nil : queryItems
        
        guard let url = urlComponents.url else {
            throw BookAPIError.invalidURL
        }
        
        let (data, _) = try await session.data(from: url)
        let response = try JSONDecoder().decode(GutendexResponse.self, from: data)
        
        return response.results.map { convertToSupabaseBook($0) }
    }
}
