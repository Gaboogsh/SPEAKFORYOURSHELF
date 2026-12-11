import Foundation
import Supabase

class SupabaseService: ObservableObject {
    static let shared = SupabaseService()
    
    let client: SupabaseClient
    
    private init() {
        // Get Supabase credentials from environment or Info.plist
        // For development, you can set these in your Xcode scheme's environment variables
        // Or add them to Info.plist and read from there
        
        // Try to get from environment first (for CI/CD)
        // Fallback to actual database credentials (already connected)
        let supabaseURL = ProcessInfo.processInfo.environment["SUPABASE_URL"] ?? 
                         Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String ??
                         "https://smtiunzawqhaahtluxgq.supabase.co"
        
        let supabaseKey = ProcessInfo.processInfo.environment["SUPABASE_ANON_KEY"] ??
                         Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String ??
                         "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNtdGl1bnphd3FoYWFodGx1eGdxIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjE1NDAzMjgsImV4cCI6MjA3NzExNjMyOH0.64xaZjUgH1HFXRlnCaKP5emZf8F0SFCfkzBV0NUoHH4"
        
        guard let url = URL(string: supabaseURL) else {
            print("[SUPABASE] ⚠️ Invalid Supabase URL: \(supabaseURL)")
            print("[SUPABASE] ⚠️ Please configure SUPABASE_URL in your environment or Info.plist")
            // Create a dummy client that will fail gracefully
            // In production, you should handle this more gracefully
            self.client = SupabaseClient(
                supabaseURL: URL(string: "https://placeholder.supabase.co")!,
                supabaseKey: "placeholder-key"
            )
            return
        }
        
        if supabaseKey == "your-anon-key-here" {
            print("[SUPABASE] ⚠️ Using placeholder API key. Please configure SUPABASE_ANON_KEY")
        }
        
        self.client = SupabaseClient(
            supabaseURL: url,
            supabaseKey: supabaseKey
        )
        
        print("[SUPABASE] ✅ Initialized with URL: \(supabaseURL)")
    }
}

// MARK: - Authentication Service
extension SupabaseService {
    
    func signUp(email: String, password: String, username: String) async throws {
        // Supabase auth signUp expects [String: AnyJSON]
        let response = try await client.auth.signUp(
            email: email,
            password: password,
            data: ["username": .string(username), "full_name": .string("")]
        )
        
        // Check if user is automatically signed in (depends on email confirmation settings)
        // If session exists, user is signed in. If not, we'll sign them in manually
        let userId = response.user.id.uuidString
        let hasSession = response.session != nil
        print("[SUPABASE] Sign up response - user: \(userId), session: \(hasSession ? "exists" : "nil")")
    }
    
    func signIn(email: String, password: String) async throws {
        // signIn returns AuthResponse
        let _ = try await client.auth.signIn(email: email, password: password)
        
        // Check if we have a session after sign in
        if let session = client.auth.currentSession {
            print("[SUPABASE] ✅ Sign in successful with session")
        } else {
            print("[SUPABASE] ⚠️ Sign in succeeded but no session found")
            throw NSError(domain: "AuthError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Sign in failed: No session created"])
        }
    }
    
    func signOut() async throws {
        try await client.auth.signOut()
    }
    
    func getCurrentUser() -> User? {
        return client.auth.currentUser
    }
    
    func getCurrentSession() -> Session? {
        return client.auth.currentSession
    }
}

// MARK: - Books Service
extension SupabaseService {
    
    func fetchBooks() async throws -> [SupabaseBook] {
        let response: [SupabaseBook] = try await client.database
            .from("books")
            .select()
            .execute()
            .value
        return response
    }
    
    func fetchUserBooks(userId: String) async throws -> [SupabaseUserBook] {
        let response: [SupabaseUserBook] = try await client.database
            .from("user_books")
            .select("*, books(*)")
            .eq("user_id", value: userId)
            .execute()
            .value
        return response
    }
    
    func addBookToLibrary(userId: String, bookId: String) async throws {
        let userBook = SupabaseUserBook(
            userId: userId,
            bookId: bookId,
            isFavorite: false,
            isFinished: false,
            readingProgress: 0.0
        )
        
        try await client.database
            .from("user_books")
            .insert(userBook)
            .execute()
    }
    
    func updateBookProgress(userId: String, bookId: String, progress: Double) async throws {
        try await client.database
            .from("user_books")
            .update(["reading_progress": progress])
            .eq("user_id", value: userId)
            .eq("book_id", value: bookId)
            .execute()
    }
    
    func toggleBookFavorite(userId: String, bookId: String, isFavorite: Bool) async throws {
        try await client.database
            .from("user_books")
            .update(["is_favorite": isFavorite])
            .eq("user_id", value: userId)
            .eq("book_id", value: bookId)
            .execute()
    }
    
    func fetchFeaturedBooks() async throws -> [SupabaseBook] {
        let response: [SupabaseBook] = try await client.database
            .from("books")
            .select()
            .eq("is_featured", value: true)
            .execute()
            .value
        return response
    }
    
    func searchBooks(query: String) async throws -> [SupabaseBook] {
        let response: [SupabaseBook] = try await client.database
            .from("books")
            .select()
            .or("title.ilike.%\(query)%,author.ilike.%\(query)%,description.ilike.%\(query)%")
            .execute()
            .value
        return response
    }
    
    func fetchBookById(bookId: String) async throws -> SupabaseBook? {
        let response: [SupabaseBook] = try await client.database
            .from("books")
            .select()
            .eq("id", value: bookId)
            .execute()
            .value
        return response.first
    }
    
    func importBook(_ book: SupabaseBook) async throws {
        var bookToImport = book
        
        // If book has gutenbergId but no content, fetch it
        if let gutenbergId = book.gutenbergId, (book.content == nil || book.content?.isEmpty == true || book.content?.contains("Loading") == true) {
            print("[IMPORT] 📚 Fetching content for Gutenberg ID: \(gutenbergId)")
            do {
                let content = try await BookAPIService.shared.fetchBookContent(gutendexId: gutenbergId)
                bookToImport = SupabaseBook(
                    id: book.id,
                    title: book.title,
                    author: book.author,
                    description: book.description,
                    coverUrl: book.coverUrl,
                    content: content, // Set the fetched content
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
                print("[IMPORT] ✅ Fetched \(content.count) characters of content")
            } catch {
                print("[IMPORT] ⚠️ Could not fetch content: \(error), importing without content")
                // Continue with original book (might have partial content)
            }
        }
        
        // Use the model directly - it's already Codable
        try await client.database
            .from("books")
            .upsert(bookToImport)
            .execute()
    }
}

// MARK: - Community Service
extension SupabaseService {
    
    func fetchPostComments(postId: String) async throws -> [SupabaseComment] {
        struct CommentParams: Codable {
            let post_id_param: String
        }
        
        let params = CommentParams(post_id_param: postId)
        
        let response: [SupabaseComment] = try await client.database
            .rpc("get_post_comments", params: params)
            .execute()
            .value
        return response
    }
    
    func fetchRandomPosts(userId: String? = nil, limit: Int = 10) async throws -> [SupabaseCommunityPost] {
        struct PostsParams: Codable {
            let post_limit: Int
            let requesting_user_id: String?
        }
        
        let params = PostsParams(post_limit: limit, requesting_user_id: userId)
        
        let response: [SupabaseCommunityPost] = try await client.database
            .rpc("get_random_posts", params: params)
            .execute()
            .value
        
        // Sort by created_at (chronological) after getting random posts
        return response.sorted { $0.createdAt < $1.createdAt }
    }
    
    // New method: Fetch 3-5 random posts in chronological order
    func fetchRandomChronologicalPosts(userId: String? = nil, minPosts: Int = 3, maxPosts: Int = 5) async throws -> [SupabaseCommunityPost] {
        // First, get a larger pool of random posts
        let poolSize = maxPosts * 3 // Get 3x more to ensure we have enough variety
        let allRandomPosts = try await fetchRandomPosts(userId: userId, limit: poolSize)
        
        // Randomly select between minPosts and maxPosts
        let selectedCount = Int.random(in: minPosts...maxPosts)
        
        // Shuffle and take the selected count, then sort chronologically
        let selected = Array(allRandomPosts.shuffled().prefix(selectedCount))
        
        // Return in chronological order (oldest first)
        return selected.sorted { $0.createdAt < $1.createdAt }
    }
    
    func fetchCommunityPosts(userId: String? = nil, chronological: Bool = false) async throws -> [SupabaseCommunityPost] {
        if chronological {
            struct PostsParams: Codable {
                let requesting_user_id: String?
            }
            
            let params = PostsParams(requesting_user_id: userId)
            
            let response: [SupabaseCommunityPost] = try await client.database
                .rpc("get_posts_with_stats", params: params)
                .execute()
                .value
            return response
        } else {
            // Use random posts for community feed
            return try await fetchRandomPosts(userId: userId, limit: 10)
        }
    }
    
    func createPost(userId: String, bookId: String?, content: String) async throws {
        // Database uses "text" column, not "content"
        // Create a struct that matches the database schema
        struct PostInsert: Codable {
            let user_id: String
            let book_id: String?
            let text: String
        }
        
        let postData = PostInsert(user_id: userId, book_id: bookId, text: content)
        
        try await client.database
            .from("community_posts")
            .insert(postData)
            .execute()
    }
    
    func togglePostLike(userId: String, postId: String) async throws {
        // Check if like exists
        let existingLikes: [SupabasePostLike] = try await client.database
            .from("post_likes")
            .select()
            .eq("user_id", value: userId)
            .eq("post_id", value: postId)
            .execute()
            .value
        
        if existingLikes.isEmpty {
            // Add like
            let like = SupabasePostLike(userId: userId, postId: postId)
            try await client.database
                .from("post_likes")
                .insert(like)
                .execute()
        } else {
            // Remove like
            try await client.database
                .from("post_likes")
                .delete()
                .eq("user_id", value: userId)
                .eq("post_id", value: postId)
                .execute()
        }
    }
    
    func addComment(userId: String, postId: String, content: String) async throws {
        // Database uses "text" column, not "content"
        struct CommentInsert: Codable {
            let user_id: String
            let post_id: String
            let text: String
        }
        
        let commentData = CommentInsert(user_id: userId, post_id: postId, text: content)
        
        try await client.database
            .from("comments")
            .insert(commentData)
            .execute()
    }
    
    func deletePost(postId: String) async throws {
        try await client.database
            .from("community_posts")
            .delete()
            .eq("id", value: postId)
            .execute()
    }
    
    // MARK: - Saved Posts
    
    func savePost(userId: String, postId: String) async throws {
        struct SavedPostInsert: Codable {
            let user_id: String
            let post_id: String
        }
        
        let savedPost = SavedPostInsert(user_id: userId, post_id: postId)
        
        try await client.database
            .from("saved_posts")
            .insert(savedPost)
            .execute()
    }
    
    func unsavePost(userId: String, postId: String) async throws {
        try await client.database
            .from("saved_posts")
            .delete()
            .eq("user_id", value: userId)
            .eq("post_id", value: postId)
            .execute()
    }
    
    func fetchSavedPosts(userId: String) async throws -> [SupabaseSavedPost] {
        let response: [SupabaseSavedPost] = try await client.database
            .from("saved_posts")
            .select()
            .eq("user_id", value: userId)
            .execute()
            .value
        return response
    }
    
    func isPostSaved(userId: String, postId: String) async throws -> Bool {
        let response: [SupabaseSavedPost] = try await client.database
            .from("saved_posts")
            .select()
            .eq("user_id", value: userId)
            .eq("post_id", value: postId)
            .execute()
            .value
        return !response.isEmpty
    }
}

// MARK: - Cart Service
extension SupabaseService {
    
    func fetchCartItems(userId: String) async throws -> [SupabaseCartItem] {
        let response: [SupabaseCartItem] = try await client.database
            .from("cart_items")
            .select()
            .eq("user_id", value: userId)
            .execute()
            .value
        return response
    }
    
    func addToCart(userId: String, bookId: String, quantity: Int = 1) async throws {
        // First try to fetch the book from database
        var book: SupabaseBook? = try? await fetchBookById(bookId: bookId)
        
        // If book not found in database, it might be from API - try to import it first
        if book == nil {
            print("[CART] Book not in database, attempting to import...")
            // For API books, we'll need the book details passed separately
            // This method will be called with bookId, so we can't import here
            // Instead, we'll throw an error and let the caller handle it
            throw NSError(domain: "CartError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Book not found in database. Please use addToCartWithBookDetails instead."])
        }
        
        // Create cart item with book details (matching actual schema)
        struct CartItemInsert: Codable {
            let user_id: String
            let book_title: String
            let book_author: String
            let book_cover_url: String?
            let price: Double
        }
        
        let cartItem = CartItemInsert(
            user_id: userId,
            book_title: book!.title,
            book_author: book!.author,
            book_cover_url: book!.coverUrl,
            price: book!.price
        )
        
        try await client.database
            .from("cart_items")
            .insert(cartItem)
            .execute()
    }
    
    // New method for adding API books directly to cart
    func addToCartWithBookDetails(userId: String, book: SupabaseBook, quantity: Int = 1) async throws {
        // First, try to import the book to database (upsert - won't fail if exists)
        do {
            try await importBook(book)
            print("[CART] ✅ Imported book to database: \(book.title)")
        } catch {
            print("[CART] ⚠️ Could not import book, but continuing with cart: \(error)")
            // Continue anyway - we can still add to cart
        }
        
        // Create cart item with book details (matching actual schema)
        struct CartItemInsert: Codable {
            let user_id: String
            let book_title: String
            let book_author: String
            let book_cover_url: String?
            let price: Double
        }
        
        let cartItem = CartItemInsert(
            user_id: userId,
            book_title: book.title,
            book_author: book.author,
            book_cover_url: book.coverUrl,
            price: book.price
        )
        
        try await client.database
            .from("cart_items")
            .insert(cartItem)
            .execute()
    }
    
    func removeFromCart(userId: String, bookId: String) async throws {
        // Delete by cart item id (bookId is actually the cart item id in this context)
        // Or delete by book_title if we have it
        try await client.database
            .from("cart_items")
            .delete()
            .eq("id", value: bookId)
            .execute()
    }
    
    func removeFromCartByItemId(userId: String, itemId: String) async throws {
        // Delete cart item by its id
        try await client.database
            .from("cart_items")
            .delete()
            .eq("id", value: itemId)
            .eq("user_id", value: userId)
            .execute()
    }
    
    func clearCart(userId: String) async throws {
        try await client.database
            .from("cart_items")
            .delete()
            .eq("user_id", value: userId)
            .execute()
    }
    
    func updateCartQuantity(userId: String, bookId: String, quantity: Int) async throws {
        // Cart items don't have quantity in current schema, so we'll just remove if quantity is 0
        if quantity <= 0 {
            try await removeFromCart(userId: userId, bookId: bookId)
        }
        // Otherwise, do nothing since quantity isn't stored
    }
    
    func createOrder(userId: String, totalAmount: Double, paymentMethod: String, cartItems: [SupabaseCartItem]) async throws -> String {
        // Create order
        struct OrderInsert: Codable {
            let user_id: String
            let total_amount: Double
            let payment_method: String
            let status: String
        }
        
        let orderData = OrderInsert(
            user_id: userId,
            total_amount: totalAmount,
            payment_method: paymentMethod,
            status: "completed"
        )
        
        let orderResponse: [SupabaseOrder] = try await client.database
            .from("orders")
            .insert(orderData)
            .select()
            .execute()
            .value
        
        guard let order = orderResponse.first, let orderId = order.id else {
            throw NSError(domain: "OrderError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create order"])
        }
        
        // Create order items
        struct OrderItemInsert: Codable {
            let order_id: String
            let book_id: String
            let quantity: Int
            let price: Double
        }
        
        for item in cartItems {
            guard let book = item.book else { continue }
            let orderItemData = OrderItemInsert(
                order_id: orderId,
                book_id: item.bookId,
                quantity: item.quantity,
                price: book.price
            )
            
            try await client.database
                .from("order_items")
                .insert(orderItemData)
                .execute()
            
            // Add books to user's library
            try await addBookToLibrary(userId: userId, bookId: item.bookId)
        }
        
        // Clear cart
        try await clearCart(userId: userId)
        
        return orderId
    }
}

// MARK: - Quotes Service
extension SupabaseService {
    
    func fetchUserQuotes(userId: String) async throws -> [SupabaseQuote] {
        let response: [SupabaseQuote] = try await client.database
            .from("saved_quotes")
            .select()
            .eq("user_id", value: userId)
            .execute()
            .value
        return response
    }
    
    func saveQuote(userId: String, bookId: String, quoteText: String, pageNumber: Int?, notes: String?) async throws {
        // Fetch book to get title and author
        guard let book = try await fetchBookById(bookId: bookId) else {
            throw NSError(domain: "QuoteError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Book not found"])
        }
        
        // Create quote with book details (matching actual schema)
        struct QuoteInsert: Codable {
            let user_id: String
            let book_title: String
            let author: String
            let quote_text: String
            let note: String?
        }
        
        let quote = QuoteInsert(
            user_id: userId,
            book_title: book.title,
            author: book.author,
            quote_text: quoteText,
            note: notes
        )
        
        try await client.database
            .from("saved_quotes")
            .insert(quote)
            .execute()
    }
    
    func deleteQuote(quoteId: String) async throws {
        try await client.database
            .from("saved_quotes")
            .delete()
            .eq("id", value: quoteId)
            .execute()
    }
}

// MARK: - Profile Service
extension SupabaseService {
    
    func fetchProfile(userId: String) async throws -> SupabaseProfile? {
        let response: [SupabaseProfile] = try await client.database
            .from("profiles")
            .select()
            .eq("id", value: userId)
            .execute()
            .value
        return response.first
    }
    
    func updateProfile(userId: String, username: String?, fullName: String?, bio: String?, avatarUrl: String?, backgroundUrl: String? = nil) async throws {
        struct ProfileUpsert: Codable {
            let id: String
            let username: String
            let full_name: String?
            let bio: String?
            let avatar_url: String?
            let background_url: String?
        }
        
        // Fetch existing profile to get current username if not provided
        let existingProfile = try await fetchProfile(userId: userId)
        
        // Determine final username:
        // 1. Use provided username if given
        // 2. Otherwise use existing username if profile exists
        // 3. Otherwise generate a unique username
        let finalUsername: String
        if let providedUsername = username, !providedUsername.isEmpty {
            finalUsername = providedUsername
        } else if let existing = existingProfile {
            finalUsername = existing.username
        } else {
            // Generate unique username based on user ID
            finalUsername = "user_\(String(userId.prefix(8)))"
        }
        
        // Use upsert to create profile if it doesn't exist, or update if it does
        // Note: If username conflict occurs, we'll catch and handle it
        let profileData = ProfileUpsert(
            id: userId,
            username: finalUsername,
            full_name: fullName,
            bio: bio,
            avatar_url: avatarUrl,
            background_url: backgroundUrl
        )
        
        do {
            try await client.database
                .from("profiles")
                .upsert(profileData)
                .execute()
        } catch {
            // If username conflict, try with a modified username
            if error.localizedDescription.contains("username") || error.localizedDescription.contains("unique") {
                print("[SUPABASE] Username conflict detected, trying with modified username")
                let modifiedUsername = "\(finalUsername)_\(String(userId.prefix(4)))"
                let modifiedProfileData = ProfileUpsert(
                    id: userId,
                    username: modifiedUsername,
                    full_name: fullName,
                    bio: bio,
                    avatar_url: avatarUrl,
                    background_url: backgroundUrl
                )
                try await client.database
                    .from("profiles")
                    .upsert(modifiedProfileData)
                    .execute()
            } else {
                throw error
            }
        }
    }
}
