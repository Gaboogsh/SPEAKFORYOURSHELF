import Foundation

// MARK: - Supabase Models

struct SupabaseProfile: Codable, Identifiable {
    let id: String
    let username: String
    let fullName: String?
    let avatarUrl: String?
    let backgroundUrl: String?
    let bio: String?
    let createdAt: Date
    let updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case username
        case fullName = "full_name"
        case avatarUrl = "avatar_url"
        case backgroundUrl = "background_url"
        case bio
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct SupabaseBook: Codable, Identifiable {
    let id: String
    let title: String
    let author: String
    let description: String?
    let coverUrl: String?
    let content: String?
    let isbn: String?
    let publicationYear: Int?
    let genre: String?
    let language: String
    let price: Double
    let isFree: Bool
    let gutenbergId: Int?
    let openlibraryId: String?
    let isFeatured: Bool
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case title
        case author
        case description
        case coverUrl = "cover_url"
        case content
        case isbn
        case publicationYear = "publication_year"
        case genre
        case language
        case price
        case isFree = "is_free"
        case gutenbergId = "gutenberg_id"
        case openlibraryId = "openlibrary_id"
        case isFeatured = "is_featured"
        case createdAt = "created_at"
    }
    
    init(id: String = UUID().uuidString, title: String, author: String, description: String? = nil, coverUrl: String? = nil, content: String? = nil, isbn: String? = nil, publicationYear: Int? = nil, genre: String? = nil, language: String = "en", price: Double = 0.0, isFree: Bool = true, gutenbergId: Int? = nil, openlibraryId: String? = nil, isFeatured: Bool = false, createdAt: Date = Date()) {
        self.id = id
        self.title = title
        self.author = author
        self.description = description
        self.coverUrl = coverUrl
        self.content = content ?? "Sample content for \(title) by \(author). This is placeholder content."
        self.isbn = isbn
        self.publicationYear = publicationYear
        self.genre = genre
        self.language = language
        self.price = price
        self.isFree = isFree
        self.gutenbergId = gutenbergId
        self.openlibraryId = openlibraryId
        self.isFeatured = isFeatured
        self.createdAt = createdAt
    }
    
    // Custom decoder to handle null content
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        author = try container.decode(String.self, forKey: .author)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        coverUrl = try container.decodeIfPresent(String.self, forKey: .coverUrl)
        content = try container.decodeIfPresent(String.self, forKey: .content) ?? "Sample content for \(title) by \(author)."
        isbn = try container.decodeIfPresent(String.self, forKey: .isbn)
        publicationYear = try container.decodeIfPresent(Int.self, forKey: .publicationYear)
        genre = try container.decodeIfPresent(String.self, forKey: .genre)
        language = try container.decodeIfPresent(String.self, forKey: .language) ?? "en"
        price = try container.decodeIfPresent(Double.self, forKey: .price) ?? 0.0
        isFree = try container.decodeIfPresent(Bool.self, forKey: .isFree) ?? true
        gutenbergId = try container.decodeIfPresent(Int.self, forKey: .gutenbergId)
        openlibraryId = try container.decodeIfPresent(String.self, forKey: .openlibraryId)
        isFeatured = try container.decodeIfPresent(Bool.self, forKey: .isFeatured) ?? false
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }
}

struct SupabaseUserBook: Codable, Identifiable {
    let id: String?
    let userId: String
    let bookId: String
    let isFavorite: Bool
    let isFinished: Bool
    let readingProgress: Double
    let dateAdded: Date
    let dateFinished: Date?
    let book: SupabaseBook?
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case bookId = "book_id"
        case isFavorite = "is_favorite"
        case isFinished = "is_finished"
        case readingProgress = "reading_progress"
        case dateAdded = "date_added"
        case dateFinished = "date_finished"
        case book = "books"
    }
    
    init(id: String? = nil, userId: String, bookId: String, isFavorite: Bool = false, isFinished: Bool = false, readingProgress: Double = 0.0, dateAdded: Date = Date(), dateFinished: Date? = nil, book: SupabaseBook? = nil) {
        self.id = id
        self.userId = userId
        self.bookId = bookId
        self.isFavorite = isFavorite
        self.isFinished = isFinished
        self.readingProgress = readingProgress
        self.dateAdded = dateAdded
        self.dateFinished = dateFinished
        self.book = book
    }
}

struct SupabaseCommunityPost: Codable, Identifiable {
    let id: String?
    let userId: String
    let username: String?
    let avatarUrl: String?
    let bookId: String?
    let bookTitle: String?
    let bookCoverUrl: String?
    let content: String
    let createdAt: Date
    let likeCount: Int?
    let userHasLiked: Bool?
    let commentCount: Int?
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case username
        case avatarUrl = "avatar_url"
        case bookId = "book_id"
        case bookTitle = "book_title"
        case bookCoverUrl = "book_cover_url"
        case content = "text"  // Database uses "text" column
        case createdAt = "created_at"
        case likeCount = "like_count"
        case userHasLiked = "user_has_liked"
        case commentCount = "comment_count"
    }
    
    init(id: String? = nil, userId: String, username: String? = nil, avatarUrl: String? = nil, bookId: String? = nil, bookTitle: String? = nil, bookCoverUrl: String? = nil, content: String, createdAt: Date = Date(), likeCount: Int? = nil, userHasLiked: Bool? = nil, commentCount: Int? = nil) {
        self.id = id
        self.userId = userId
        self.username = username
        self.avatarUrl = avatarUrl
        self.bookId = bookId
        self.bookTitle = bookTitle
        self.bookCoverUrl = bookCoverUrl
        self.content = content
        self.createdAt = createdAt
        self.likeCount = likeCount
        self.userHasLiked = userHasLiked
        self.commentCount = commentCount
    }
}

struct SupabasePostLike: Codable, Identifiable {
    let id: String?
    let userId: String
    let postId: String
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case postId = "post_id"
        case createdAt = "created_at"
    }
    
    init(id: String? = nil, userId: String, postId: String, createdAt: Date = Date()) {
        self.id = id
        self.userId = userId
        self.postId = postId
        self.createdAt = createdAt
    }
}

struct SupabaseComment: Codable, Identifiable {
    let id: String?
    let userId: String
    let postId: String
    let content: String
    let createdAt: Date
    let updatedAt: Date
    let username: String?
    let avatarUrl: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case postId = "post_id"
        case content = "text"  // Database uses "text" column
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case username
        case avatarUrl = "avatar_url"
    }
    
    init(id: String? = nil, userId: String, postId: String, content: String, createdAt: Date = Date(), updatedAt: Date = Date(), username: String? = nil, avatarUrl: String? = nil) {
        self.id = id
        self.userId = userId
        self.postId = postId
        self.content = content
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.username = username
        self.avatarUrl = avatarUrl
    }
}

struct SupabaseCartItem: Codable, Identifiable {
    let id: String?
    let userId: String
    let bookTitle: String
    let bookAuthor: String
    let bookCoverUrl: String?
    let price: Double
    let createdAt: Date
    
    // Computed property to match existing code expectations
    var bookId: String {
        return id ?? UUID().uuidString // Use cart item ID as identifier
    }
    
    var quantity: Int {
        return 1 // Default quantity is 1
    }
    
    var book: SupabaseBook? {
        // Create a minimal book object from cart item data
        return SupabaseBook(
            id: id ?? UUID().uuidString,
            title: bookTitle,
            author: bookAuthor,
            description: nil,
            coverUrl: bookCoverUrl,
            content: nil,
            isbn: nil,
            publicationYear: nil,
            genre: nil,
            language: "en",
            price: price,
            isFree: price == 0.0,
            gutenbergId: nil,
            openlibraryId: nil,
            isFeatured: false
        )
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case bookTitle = "book_title"
        case bookAuthor = "book_author"
        case bookCoverUrl = "book_cover_url"
        case price
        case createdAt = "created_at"
    }
    
    init(id: String? = nil, userId: String, bookTitle: String, bookAuthor: String, bookCoverUrl: String? = nil, price: Double = 0.0, createdAt: Date = Date()) {
        self.id = id
        self.userId = userId
        self.bookTitle = bookTitle
        self.bookAuthor = bookAuthor
        self.bookCoverUrl = bookCoverUrl
        self.price = price
        self.createdAt = createdAt
    }
}

struct SupabaseQuote: Codable, Identifiable {
    let id: String?
    let userId: String
    let bookTitle: String
    let author: String
    let quoteText: String
    let notes: String?
    let createdAt: Date
    let updatedAt: Date
    
    // Computed properties for compatibility
    var bookId: String {
        return id ?? UUID().uuidString
    }
    
    var book: SupabaseBook? {
        // Create a minimal book object from quote data
        return SupabaseBook(
            id: id ?? UUID().uuidString,
            title: bookTitle,
            author: author,
            description: nil,
            coverUrl: nil,
            content: nil,
            isbn: nil,
            publicationYear: nil,
            genre: nil,
            language: "en",
            price: 0.0,
            isFree: true,
            gutenbergId: nil,
            openlibraryId: nil,
            isFeatured: false
        )
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case bookTitle = "book_title"
        case author
        case quoteText = "quote_text"
        case notes = "note"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
    
    init(id: String? = nil, userId: String, bookTitle: String, author: String, quoteText: String, notes: String? = nil, createdAt: Date = Date(), updatedAt: Date = Date()) {
        self.id = id
        self.userId = userId
        self.bookTitle = bookTitle
        self.author = author
        self.quoteText = quoteText
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

struct SupabaseOrder: Codable, Identifiable {
    let id: String?
    let userId: String
    let totalAmount: Double
    let paymentMethod: String?
    let status: String
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case totalAmount = "total_amount"
        case paymentMethod = "payment_method"
        case status
        case createdAt = "created_at"
    }
}

struct SupabaseReadingSession: Codable, Identifiable {
    let id: String?
    let userId: String
    let bookId: String
    let startPosition: Int
    let endPosition: Int?
    let durationSeconds: Int?
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case bookId = "book_id"
        case startPosition = "start_position"
        case endPosition = "end_position"
        case durationSeconds = "duration_seconds"
        case createdAt = "created_at"
    }
}

// MARK: - Extensions for converting between local and Supabase models

extension Book {
    func toSupabaseBook() -> SupabaseBook {
        return SupabaseBook(
            id: self.id,
            title: self.title,
            author: self.author,
            description: nil,
            coverUrl: self.coverName,
            content: self.content,
            isbn: nil,
            publicationYear: nil,
            genre: nil,
            language: "en",
            price: 0.0,
            isFree: true,
            gutenbergId: nil,
            openlibraryId: nil,
            isFeatured: false
        )
    }
    
    static func fromSupabaseBook(_ supabaseBook: SupabaseBook) -> Book {
        // Content is for full book text, description is for synopsis/preview
        // If content is nil, we'll load it when the book is opened
        // For now, use a placeholder that indicates content needs to be loaded
        let bookContent: String
        if let content = supabaseBook.content, !content.isEmpty {
            bookContent = content
        } else if let gutenbergId = supabaseBook.gutenbergId {
            // For Gutenberg books, content will be loaded when opened
            bookContent = "Loading book content...\n\nThis book is available from Project Gutenberg. Content will be loaded when you start reading."
        } else {
            // Fallback to description only if no content and not a Gutenberg book
            bookContent = supabaseBook.description ?? "No content available"
        }
        
        return Book(
            id: supabaseBook.id,
            title: supabaseBook.title,
            author: supabaseBook.author,
            coverName: supabaseBook.coverUrl ?? "",
            content: bookContent
        )
    }
}

extension Quote {
    func toSupabaseQuote(userId: String, bookTitle: String, author: String) -> SupabaseQuote {
        return SupabaseQuote(
            id: self.id,
            userId: userId,
            bookTitle: bookTitle,
            author: author,
            quoteText: self.text,
            notes: nil
        )
    }
    
    static func fromSupabaseQuote(_ supabaseQuote: SupabaseQuote) -> Quote {
        return Quote(
            id: supabaseQuote.id ?? UUID().uuidString,
            text: supabaseQuote.quoteText,
            bookTitle: supabaseQuote.bookTitle
        )
    }
}

// MARK: - Saved Posts

struct SupabaseSavedPost: Codable, Identifiable {
    let id: String?
    let userId: String
    let postId: String
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case postId = "post_id"
        case createdAt = "created_at"
    }
}
