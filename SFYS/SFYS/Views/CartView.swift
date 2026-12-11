import SwiftUI

struct CartView: View {
    @EnvironmentObject var authManager: AuthManager
    @Binding var cartItems: [SupabaseCartItem]
    @Environment(\.dismiss) var dismiss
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
            sum + (item.book?.price ?? 0.0) * Double(item.quantity)
        }
    }
    
    var body: some View {
        NavigationView {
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
                                    // Payment method icon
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
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: {
                        NotificationCenter.default.post(name: NSNotification.Name("SwitchToTab"), object: 4)
                        dismiss()
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "person.circle.fill")
                            Text("Profile")
                        }
                        .foregroundColor(.purple)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showPaymentOptions) {
                PaymentMethodSheet(selectedMethod: $selectedPaymentMethod, methods: paymentMethods)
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
                // Reload cart
                let items = await DataService.shared.fetchCartItems(userId: userId)
                await MainActor.run {
                    self.cartItems = items
                }
            }
        }
    }
    
    private func removeItem(item: SupabaseCartItem) {
        guard let userId = authManager.userId, let itemId = item.id else { return }
        
        Task {
            do {
                try await SupabaseService.shared.removeFromCartByItemId(userId: userId, itemId: itemId)
                // Reload cart
                let items = await DataService.shared.fetchCartItems(userId: userId)
                await MainActor.run {
                    self.cartItems = items
                }
            } catch {
                print("[CART] Error removing item: \(error)")
                // Fallback: try by book title
                let success = await DataService.shared.removeFromCart(
                    userId: userId,
                    bookId: itemId
                )
                if success {
                    // Reload cart
                    let items = await DataService.shared.fetchCartItems(userId: userId)
                    await MainActor.run {
                        self.cartItems = items
                    }
                }
            }
        }
    }
    
    private func checkout() {
        guard let userId = authManager.userId else { return }
        
        processing = true
        
        Task {
            var successCount = 0
            var failedBooks: [String] = []
            
            // First, ensure all books are imported to database
            for item in cartItems {
                if let book = item.book {
                    // Check if book exists, if not import it
                    do {
                        let existing = try? await SupabaseService.shared.fetchBookById(bookId: item.bookId)
                        if existing == nil {
                            // Import the book
                            try? await SupabaseService.shared.importBook(book)
                            print("[CART] ✅ Imported book \(book.title) before adding to library")
                        }
                    } catch {
                        print("[CART] ⚠️ Could not import book \(book.title): \(error)")
                    }
                }
            }
            
            // Now add all books to library one by one
            for item in cartItems {
                let success = await DataService.shared.addBookToLibrary(
                    userId: userId,
                    bookId: item.bookId
                )
                
                if success {
                    successCount += 1
                    print("[CART] ✅ Added \(item.book?.title ?? "book") to library")
                } else {
                    if let bookTitle = item.book?.title {
                        failedBooks.append(bookTitle)
                        print("[CART] ❌ Failed to add \(bookTitle) to library")
                    }
                }
                
                // Small delay to prevent overwhelming the system
                try? await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds
            }
            
            // Clear cart only if at least some books were added
            if successCount > 0 {
                let _ = await DataService.shared.clearCart(userId: userId)
            }
            
            await MainActor.run {
                processing = false
                
                if successCount == cartItems.count {
                    // All books added successfully
                    success = true
                    cartItems.removeAll()
                    
                    // Haptic feedback
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.success)
                    
                    // Show success message
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                        dismiss()
                    }
                } else if successCount > 0 {
                    // Some books added
                    success = true
                    cartItems.removeAll()
                    
                    // Haptic feedback
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.warning)
                    
                    // Show partial success
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                        dismiss()
                    }
                } else {
                    // All failed - show error
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.error)
                    print("[CART] Failed to add books to library")
                }
            }
        }
    }
}

// MARK: - Cart Item Row

struct CartItemRow: View {
    let item: SupabaseCartItem
    let book: SupabaseBook
    let onQuantityChange: (Int) -> Void
    let onRemove: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            // Book Cover
            BookCoverImage(
                coverUrl: book.coverUrl,
                title: book.title,
                width: 60,
                height: 90,
                cornerRadius: 8
            )
            
            // Book Info
            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(.headline)
                    .lineLimit(2)
                
                Text(book.author)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text("$\(String(format: "%.2f", book.price))")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.purple)
            }
            
            Spacer()
            
            // Quantity Controls
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    Button(action: {
                        if item.quantity > 1 {
                            onQuantityChange(item.quantity - 1)
                        }
                    }) {
                        Image(systemName: "minus.circle.fill")
                            .foregroundColor(item.quantity > 1 ? .purple : .gray)
                            .font(.title3)
                    }
                    .disabled(item.quantity <= 1)
                    
                    Text("\(max(item.quantity, 1))")
                        .font(.headline)
                        .frame(minWidth: 30)
                    
                    Button(action: {
                        onQuantityChange(max(item.quantity, 1) + 1)
                    }) {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(.purple)
                            .font(.title3)
                    }
                }
                
                Button(action: onRemove) {
                    Image(systemName: "trash")
                        .foregroundColor(.red)
                        .font(.caption)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

// MARK: - Payment Method Sheet

struct PaymentMethodSheet: View {
    @Binding var selectedMethod: String
    let methods: [(String, String)] // (name, icon)
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            List {
                ForEach(methods, id: \.0) { method in
                    Button(action: {
                        selectedMethod = method.0
                        dismiss()
                    }) {
                        HStack(spacing: 12) {
                            Image(systemName: method.1)
                                .foregroundColor(.purple)
                                .font(.title3)
                                .frame(width: 30)
                            Text(method.0)
                                .foregroundColor(.primary)
                            Spacer()
                            if selectedMethod == method.0 {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.purple)
                                    .fontWeight(.semibold)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Payment Method")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// Note: SupabaseCartItem already conforms to Identifiable in SupabaseModels.swift
