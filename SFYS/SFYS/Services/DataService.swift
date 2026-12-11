import Foundation
import SwiftUI

// MARK: - Unified Data Service
// Handles both Supabase and Mock Data with automatic fallback

@MainActor
class DataService: ObservableObject {
    static let shared = DataService()
    
    @Published var useMockData = false
    @Published var isLoading = false
    
    private let supabase = SupabaseService.shared
    private let mockData = MockDataService.shared
    
    private init() {
        // Check if we should use mock data
        checkConnection()
    }
    
    private func checkConnection() {
        Task {
            do {
                // Try to fetch one book to test connection
                _ = try await supabase.fetchBooks()
                useMockData = false
            } catch {
                print("[DATA_SERVICE] Supabase unavailable, using mock data: \(error)")
                useMockData = true
            }
        }
    }
    
    // MARK: - Books
    
    func fetchBooks() async -> [SupabaseBook] {
        if useMockData {
            return mockData.getMockBooks()
        }
        
        do {
            let books = try await supabase.fetchBooks()
            // Ensure all books have content
            return books.map { book in
                if book.content == nil || book.content!.isEmpty {
                    return SupabaseBook(
                        id: book.id,
                        title: book.title,
                        author: book.author,
                        description: book.description,
                        coverUrl: book.coverUrl ?? getDefaultCoverUrl(for: book.title),
                        content: "Sample content for \(book.title) by \(book.author). This is placeholder content.",
                        isbn: book.isbn,
                        publicationYear: book.publicationYear,
                        genre: book.genre,
                        language: book.language,
                        price: book.price,
                        isFree: book.isFree,
                        gutenbergId: book.gutenbergId,
                        openlibraryId: book.openlibraryId,
                        isFeatured: book.isFeatured,
                        createdAt: book.createdAt
                    )
                }
                return book
            }
        } catch {
            print("[DATA_SERVICE] Error fetching books, using mock: \(error)")
            return mockData.getMockBooks()
        }
    }
    
    func fetchFeaturedBooks() async -> [SupabaseBook] {
        if useMockData {
            return mockData.getMockBooks().filter { $0.isFeatured }
        }
        
        do {
            let books = try await supabase.fetchFeaturedBooks()
            return books.map { ensureBookHasContent($0) }
        } catch {
            print("[DATA_SERVICE] Error fetching featured books, using mock: \(error)")
            return mockData.getMockBooks().filter { $0.isFeatured }
        }
    }
    
    func fetchUserBooks(userId: String) async -> [SupabaseUserBook] {
        if useMockData {
            // Return empty for mock - user hasn't added books yet
            return []
        }
        
        do {
            // Ensure userId is a valid UUID
            let validUserId = ensureValidUUID(userId)
            return try await supabase.fetchUserBooks(userId: validUserId)
        } catch {
            print("[DATA_SERVICE] Error fetching user books: \(error)")
            return []
        }
    }
    
    func addBookToLibrary(userId: String, bookId: String) async -> Bool {
        do {
            let validUserId = ensureValidUUID(userId)
            
            if useMockData {
                print("[DATA_SERVICE] ✅ Mock: Added book \(bookId) to library for user \(validUserId)")
                return true
            }
            
            // First, check if book exists in database
            // If not, we need to import it first
            let existingBook = try? await supabase.fetchBookById(bookId: bookId)
            if existingBook == nil {
                // Book doesn't exist, try to find it in our mock data
                print("[DATA_SERVICE] ⚠️ Book \(bookId) not found in database, attempting to import...")
                
                // Try to find in mock data
                let mockBooks = mockData.getMockBooks()
                if let mockBook = mockBooks.first(where: { $0.id == bookId }) {
                    do {
                        try await supabase.importBook(mockBook)
                        print("[DATA_SERVICE] ✅ Imported book \(mockBook.title) to database")
                    } catch {
                        print("[DATA_SERVICE] ❌ Failed to import book: \(error)")
                        // Continue anyway - might work if book exists but fetch failed
                    }
                } else {
                    print("[DATA_SERVICE] ⚠️ Book not found in mock data either")
                }
            }
            
            // Now try to add to library
            try await supabase.addBookToLibrary(userId: validUserId, bookId: bookId)
            print("[DATA_SERVICE] ✅ Successfully added book \(bookId) to library")
            return true
        } catch {
            print("[DATA_SERVICE] ❌ Error adding book to library: \(error)")
            
            // Check if it's a duplicate key error (book already in library)
            let errorString = error.localizedDescription.lowercased()
            if errorString.contains("duplicate") || errorString.contains("unique") {
                print("[DATA_SERVICE] ℹ️ Book already in library")
                return true // Consider it success if already added
            }
            
            // Even if it fails, return true in mock mode
            if useMockData {
                return true
            }
            return false
        }
    }
    
    // MARK: - Cart
    
    func fetchCartItems(userId: String) async -> [SupabaseCartItem] {
        if useMockData {
            return []
        }
        
        do {
            let validUserId = ensureValidUUID(userId)
            return try await supabase.fetchCartItems(userId: validUserId)
        } catch {
            print("[DATA_SERVICE] Error fetching cart: \(error)")
            return []
        }
    }
    
    func addToCart(userId: String, bookId: String, quantity: Int = 1) async -> Bool {
        if useMockData {
            print("[DATA_SERVICE] Mock: Added book \(bookId) to cart")
            return true
        }
        
        // Check if book already exists in cart
        let existingCart = await fetchCartItems(userId: userId)
        if existingCart.contains(where: { $0.bookId == bookId }) {
            print("[DATA_SERVICE] Book already in cart, skipping duplicate")
            return false // Don't add duplicate
        }
        
        do {
            let validUserId = ensureValidUUID(userId)
            try await supabase.addToCart(userId: validUserId, bookId: bookId, quantity: quantity)
            return true
        } catch {
            print("[DATA_SERVICE] Error adding to cart: \(error)")
            return false
        }
    }
    
    // New method for adding API books to cart
    func addToCartWithBook(userId: String, book: SupabaseBook, quantity: Int = 1) async -> Bool {
        if useMockData {
            print("[DATA_SERVICE] Mock: Added book \(book.title) to cart")
            return true
        }
        
        // Check if book already exists in cart (by title and author)
        let existingCart = await fetchCartItems(userId: userId)
        if existingCart.contains(where: { $0.bookTitle == book.title && $0.bookAuthor == book.author }) {
            print("[DATA_SERVICE] Book already in cart, skipping duplicate")
            return false // Don't add duplicate
        }
        
        do {
            let validUserId = ensureValidUUID(userId)
            try await supabase.addToCartWithBookDetails(userId: validUserId, book: book, quantity: quantity)
            print("[DATA_SERVICE] ✅ Added API book to cart: \(book.title)")
            return true
        } catch {
            print("[DATA_SERVICE] ❌ Error adding API book to cart: \(error)")
            return false
        }
    }
    
    func removeFromCart(userId: String, bookId: String) async -> Bool {
        if useMockData {
            return true
        }
        
        do {
            let validUserId = ensureValidUUID(userId)
            try await supabase.removeFromCart(userId: validUserId, bookId: bookId)
            return true
        } catch {
            print("[DATA_SERVICE] Error removing from cart: \(error)")
            return false
        }
    }
    
    func clearCart(userId: String) async -> Bool {
        if useMockData {
            return true
        }
        
        do {
            let validUserId = ensureValidUUID(userId)
            try await supabase.clearCart(userId: validUserId)
            return true
        } catch {
            print("[DATA_SERVICE] Error clearing cart: \(error)")
            return false
        }
    }
    
    func updateCartQuantity(userId: String, bookId: String, quantity: Int) async -> Bool {
        if useMockData {
            return true
        }
        
        do {
            let validUserId = ensureValidUUID(userId)
            try await supabase.updateCartQuantity(userId: validUserId, bookId: bookId, quantity: quantity)
            return true
        } catch {
            print("[DATA_SERVICE] Error updating cart quantity: \(error)")
            return false
        }
    }
    
    // MARK: - Community
    
    func fetchPosts(userId: String?) async -> [SupabaseCommunityPost] {
        if useMockData {
            return mockData.getMockPosts()
        }
        
        do {
            let validUserId = userId != nil ? ensureValidUUID(userId!) : nil
            // Fetch 3-5 random posts in chronological order
            return try await supabase.fetchRandomChronologicalPosts(userId: validUserId, minPosts: 3, maxPosts: 5)
        } catch {
            print("[DATA_SERVICE] Error fetching posts, using mock: \(error)")
            return mockData.getMockPosts()
        }
    }
    
    func deletePost(postId: String) async -> Bool {
        if useMockData {
            return true
        }
        
        do {
            // Add delete method to SupabaseService if not exists
            try await supabase.client.database
                .from("community_posts")
                .delete()
                .eq("id", value: postId)
                .execute()
            return true
        } catch {
            print("[DATA_SERVICE] Error deleting post: \(error)")
            return false
        }
    }
    
    // MARK: - Helper Functions
    
    private func ensureBookHasContent(_ book: SupabaseBook) -> SupabaseBook {
        if book.content == nil || book.content!.isEmpty {
            return SupabaseBook(
                id: book.id,
                title: book.title,
                author: book.author,
                description: book.description,
                coverUrl: book.coverUrl ?? getDefaultCoverUrl(for: book.title),
                content: "Sample content for \(book.title) by \(book.author).",
                isbn: book.isbn,
                publicationYear: book.publicationYear,
                genre: book.genre,
                language: book.language,
                price: book.price,
                isFree: book.isFree,
                gutenbergId: book.gutenbergId,
                openlibraryId: book.openlibraryId,
                isFeatured: book.isFeatured,
                createdAt: book.createdAt
            )
        }
        return book
    }
    
    private func getDefaultCoverUrl(for title: String) -> String {
        // Use Unsplash for book covers
        let encodedTitle = title.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "book"
        return "https://images.unsplash.com/photo-1544947950-fa07a98d237f?w=400&q=80"
    }
    
    private func ensureValidUUID(_ userId: String) -> String {
        // If it's already a valid UUID, return it
        if UUID(uuidString: userId) != nil {
            return userId
        }
        
        // If it's an email-based ID like "local-gabo1-gmail-com", try to get actual UUID from auth
        // For mock/offline mode, we'll create a deterministic UUID
        
        // Try to get from AuthManager if available (this would be the real user ID)
        // For now, create a deterministic UUID from the string
        
        // Use a simple hash function to create consistent UUIDs
        var hash: UInt64 = 0
        for char in userId.utf8 {
            hash = hash &* 31 &+ UInt64(char)
        }
        
        // Create UUID v4-like format (but deterministic)
        // Format: xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx
        let uuidString = String(format: "%08x-%04x-4%03x-%01x%03x-%012x",
                                UInt32(truncatingIfNeeded: hash),
                                UInt16(truncatingIfNeeded: hash >> 32) & 0xFFFF,
                                UInt16(truncatingIfNeeded: hash >> 48) & 0x0FFF,
                                (UInt8(truncatingIfNeeded: hash >> 60) & 0x3) | 0x8,
                                UInt16(truncatingIfNeeded: hash >> 52) & 0x0FFF,
                                hash & 0xFFFFFFFFFFFF)
        
        // Validate it's a proper UUID
        if let uuid = UUID(uuidString: uuidString) {
            return uuid.uuidString
        }
        
        // Final fallback - create a UUID from the hash
        return UUID().uuidString // This won't be consistent, but it will work
    }
}

