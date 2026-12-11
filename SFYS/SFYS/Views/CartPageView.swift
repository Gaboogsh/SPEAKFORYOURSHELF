import SwiftUI

struct CartPageView: View {
    @EnvironmentObject var authManager: AuthManager
    @Environment(\.dismiss) var dismiss
    @State private var cartItems: [SupabaseCartItem] = []
    @State private var processing = false
    @State private var success = false
    @State private var selectedPaymentMethod: String = "Apple Pay"
    @State private var showPaymentOptions = false
    
    let paymentMethods = [
        ("Apple Pay", "applelogo"),
        ("Credit Card", "creditcard.fill"),
        ("PayPal", "creditcard.trianglebadge.exclamationmark"),
        ("Debit Card", "creditcard")
    ]
    
    var total: Double {
        cartItems.reduce(0.0) { sum, item in
            sum + (item.book?.price ?? 0.0) * Double(max(item.quantity, 1))
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if cartItems.isEmpty {
                    Spacer()
                    VStack(spacing: 20) {
                        Image(systemName: "cart")
                            .font(.system(size: 60))
                            .foregroundColor(.gray.opacity(0.5))
                        Text("Your cart is empty")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Text("Add some books to get started!")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            ForEach(cartItems) { item in
                                if let book = item.book {
                                    CartItemRow(item: item, book: book) { newQuantity in
                                        updateQuantity(item: item, quantity: newQuantity)
                                    } onRemove: {
                                        removeItem(item: item)
                                    }
                                }
                            }
                        }
                        .padding()
                    }
                    
                    // Checkout Section
                    VStack(spacing: 16) {
                        Divider()
                        
                        // Payment Method Selection
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Payment Method")
                                .font(.headline)
                            
                            Button(action: { showPaymentOptions = true }) {
                                HStack(spacing: 12) {
                                    let methodIcon = paymentMethods.first(where: { $0.0 == selectedPaymentMethod })?.1 ?? "creditcard.fill"
                                    Image(systemName: methodIcon)
                                        .foregroundColor(.purple)
                                        .font(.title3)
                                    Text(selectedPaymentMethod)
                                        .foregroundColor(.primary)
                                        .fontWeight(.medium)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundColor(.secondary)
                                        .font(.caption)
                                }
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                            }
                        }
                        .padding(.horizontal)
                        
                        // Total
                        HStack {
                            Text("Total:")
                                .font(.headline)
                            Spacer()
                            Text("$\(String(format: "%.2f", total))")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.purple)
                        }
                        .padding(.horizontal)
                        
                        // Checkout Button
                        if processing {
                            HStack(spacing: 12) {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                Text("Processing Purchase...")
                                    .foregroundColor(.white)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.purple.opacity(0.7))
                            .cornerRadius(12)
                            .padding(.horizontal)
                        } else if success {
                            HStack(spacing: 12) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.title3)
                                Text("Purchase Complete! ✅")
                                    .font(.headline)
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                LinearGradient(
                                    colors: [Color.green, Color.green.opacity(0.8)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(14)
                            .shadow(color: Color.green.opacity(0.3), radius: 8, y: 4)
                            .padding(.horizontal)
                        } else {
                            Button(action: checkout) {
                                HStack(spacing: 12) {
                                    let methodIcon = paymentMethods.first(where: { $0.0 == selectedPaymentMethod })?.1 ?? "creditcard.fill"
                                    Image(systemName: methodIcon)
                                        .font(.title3)
                                    Text("Checkout - $\(String(format: "%.2f", total))")
                                }
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(
                                    LinearGradient(
                                        colors: [Color.purple, Color.purple.opacity(0.8)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(14)
                                .shadow(color: Color.purple.opacity(0.3), radius: 8, y: 4)
                            }
                            .disabled(selectedPaymentMethod.isEmpty || cartItems.isEmpty)
                            .padding(.horizontal)
                        }
                    }
                    .padding(.vertical)
                    .background(Color(.systemBackground))
                }
            }
            .navigationTitle("Shopping Cart")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: {
                        dismiss()
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                        .foregroundColor(.primary)
                    }
                }
            }
            .onAppear {
                loadCart()
            }
            .sheet(isPresented: $showPaymentOptions) {
                PaymentMethodSheet(selectedMethod: $selectedPaymentMethod, methods: paymentMethods)
            }
        }
    }
    
    private func loadCart() {
        guard let userId = authManager.userId else { return }
        Task {
            let items = await DataService.shared.fetchCartItems(userId: userId)
            await MainActor.run {
                self.cartItems = items
            }
        }
    }
    
    private func updateQuantity(item: SupabaseCartItem, quantity: Int) {
        guard let userId = authManager.userId else { return }
        
        Task {
            let success = await DataService.shared.updateCartQuantity(
                userId: userId,
                bookId: item.bookId,
                quantity: quantity
            )
            
            if success {
                loadCart()
            }
        }
    }
    
    private func removeItem(item: SupabaseCartItem) {
        guard let userId = authManager.userId, let itemId = item.id else { return }
        
        Task {
            do {
                try await SupabaseService.shared.removeFromCartByItemId(userId: userId, itemId: itemId)
                await MainActor.run {
                    loadCart()
                }
            } catch {
                print("[CART] Error removing item: \(error)")
                // Fallback: try by book title
                let success = await DataService.shared.removeFromCart(
                    userId: userId,
                    bookId: itemId
                )
                if success {
                    loadCart()
                }
            }
        }
    }
    
    private func checkout() {
        guard let userId = authManager.userId else { return }
        
        processing = true
        
        Task {
            var successCount = 0
            
            // First, ensure all books are imported to database BEFORE adding to library
            var importedBookIds: [String: String] = [:] // Map cart item ID to actual book ID
            
            for item in cartItems {
                if let book = item.book {
                    do {
                        // Check if book exists by title and author (since API books might have different IDs)
                        var existingBook: SupabaseBook? = nil
                        
                        // Try to find by ID first
                        if let existing = try? await SupabaseService.shared.fetchBookById(bookId: book.id) {
                            existingBook = existing
                        } else {
                            // Try to find by title and author
                            let allBooks = try? await SupabaseService.shared.fetchBooks()
                            existingBook = allBooks?.first(where: { $0.title == book.title && $0.author == book.author })
                        }
                        
                        if let existing = existingBook {
                            // Book already exists, use its ID
                            importedBookIds[item.id ?? ""] = existing.id
                            print("[CART] Book already in database: \(book.title) (ID: \(existing.id))")
                        } else {
                            // Import the book first (this will fetch content if gutenbergId exists)
                            print("[CART] Importing book to database with content: \(book.title)")
                            
                            // If book has gutenbergId, ensure we fetch content
                            var bookToImport = book
                            if let gutenbergId = book.gutenbergId, (book.content == nil || book.content?.isEmpty == true || book.content?.contains("Loading") == true) {
                                print("[CART] 📚 Fetching full content from Gutenberg for: \(book.title)")
                                do {
                                    let content = try await BookAPIService.shared.fetchBookContent(gutendexId: gutenbergId)
                                    bookToImport = SupabaseBook(
                                        id: book.id,
                                        title: book.title,
                                        author: book.author,
                                        description: book.description,
                                        coverUrl: book.coverUrl,
                                        content: content,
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
                                    print("[CART] ✅ Fetched \(content.count) characters of content")
                                } catch {
                                    print("[CART] ⚠️ Could not fetch content: \(error), importing anyway")
                                }
                            }
                            
                            try await SupabaseService.shared.importBook(bookToImport)
                            // Wait a bit for the database to process
                            try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
                            
                            // Fetch the imported book to get its actual ID
                            let allBooks = try? await SupabaseService.shared.fetchBooks()
                            if let imported = allBooks?.first(where: { $0.title == book.title && $0.author == book.author }) {
                                importedBookIds[item.id ?? ""] = imported.id
                                print("[CART] ✅ Imported book with content: \(book.title) (ID: \(imported.id))")
                            } else {
                                // Fallback to original ID
                                importedBookIds[item.id ?? ""] = book.id
                            }
                        }
                    } catch {
                        print("[CART] ⚠️ Could not import book: \(error)")
                        // Use original book ID as fallback
                        importedBookIds[item.id ?? ""] = book.id
                    }
                }
            }
            
            // Now add all books to library using the correct IDs
            for item in cartItems {
                if let itemId = item.id, let bookIdToUse = importedBookIds[itemId] {
                    let success = await DataService.shared.addBookToLibrary(
                        userId: userId,
                        bookId: bookIdToUse
                    )
                    
                    if success {
                        successCount += 1
                        print("[CART] ✅ Added book to library: \(item.bookTitle)")
                    } else {
                        print("[CART] ❌ Failed to add book \(item.bookTitle) to library")
                    }
                }
                
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
            
            // Clear cart
            if successCount > 0 {
                let _ = await DataService.shared.clearCart(userId: userId)
            }
            
            await MainActor.run {
                processing = false
                
                if successCount == cartItems.count {
                    success = true
                    cartItems.removeAll()
                    
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.success)
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                        success = false
                        loadCart()
                    }
                } else if successCount > 0 {
                    success = true
                    cartItems.removeAll()
                    
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.warning)
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                        success = false
                        loadCart()
                    }
                } else {
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.error)
                }
            }
        }
    }
}

