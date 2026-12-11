import SwiftUI

struct BookDetailShopView: View {
    let book: SupabaseBook
    @Binding var cartItems: [SupabaseCartItem]
    @EnvironmentObject var authManager: AuthManager
    @State private var added = false
    @State private var expanded = false
    @State private var isLoading = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Book Cover
                BookCoverImage(
                    coverUrl: book.coverUrl,
                    title: book.title,
                    width: 200,
                    height: 320,
                    cornerRadius: 20
                )
                .padding(.top, 10)
                
                // Book Title and Author
                VStack(spacing: 8) {
                    Text(book.title)
                        .font(.title2)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    
                    Text("by \(book.author)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    if let genre = book.genre {
                        Text(genre)
                            .font(.caption)
                            .foregroundColor(.purple)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(Color.purple.opacity(0.1))
                            .cornerRadius(8)
                    }
                }
                
                // Price
                HStack {
                    if book.isFree {
                        Text("FREE")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(.green)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.green.opacity(0.2))
                            .cornerRadius(8)
                    } else {
                        Text("$\(String(format: "%.2f", book.price))")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.purple)
                    }
                }
                
                // Description / Synopsis
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "text.alignleft")
                            .foregroundColor(.purple)
                        Text("Synopsis")
                            .font(.title3)
                            .fontWeight(.bold)
                    }
                    .padding(.horizontal)
                    
                    if let description = book.description, !description.isEmpty {
                        // Show full description in detail view (this is the shop, so show full)
                        Text(description)
                            .font(.body)
                            .lineSpacing(6)
                            .multilineTextAlignment(.leading)
                            .foregroundColor(.primary)
                            .lineLimit(expanded ? nil : 8)
                            .padding(.horizontal)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color(.systemBackground))
                            )
                            .padding(.horizontal)
                        
                        if description.count > 300 {
                            Button(action: {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    expanded.toggle()
                                }
                            }) {
                                HStack {
                                    Text(expanded ? "Show less" : "Show more")
                                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.purple)
                            }
                            .padding(.horizontal)
                            .padding(.top, 4)
                        }
                    } else {
                        Text("No synopsis available for this book.")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .italic()
                            .padding(.horizontal)
                            .padding(.vertical, 8)
                    }
                }
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(
                            LinearGradient(
                                colors: [Color.purple.opacity(0.05), Color.blue.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .padding(.horizontal)
                
                // Additional Info
                VStack(alignment: .leading, spacing: 12) {
                    if let year = book.publicationYear {
                        InfoRow(icon: "calendar", label: "Published", value: "\(year)")
                    }
                    if !book.language.isEmpty {
                        InfoRow(icon: "globe", label: "Language", value: book.language.uppercased())
                    }
                    if book.isFree {
                        InfoRow(icon: "gift.fill", label: "Status", value: "Free eBook")
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color(.systemGray6))
                )
                .padding(.horizontal)
                
                // Add to Cart Button
                Button(action: addToCart) {
                    HStack(spacing: 12) {
                        if isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            Text("Adding...")
                        } else if added {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title3)
                            Text("Added to Cart!")
                        } else {
                            Image(systemName: "cart.badge.plus")
                                .font(.title3)
                            Text("Add to Cart")
                        }
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        Group {
                            if added {
                                LinearGradient(
                                    colors: [Color.green, Color.green.opacity(0.8)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            } else {
                                LinearGradient(
                                    colors: [Color.purple, Color.purple.opacity(0.8)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            }
                        }
                    )
                    .cornerRadius(14)
                    .shadow(color: (added ? Color.green : Color.purple).opacity(0.3), radius: 8, y: 4)
                    .scaleEffect(added ? 0.98 : 1.0)
                }
                .disabled(isLoading || added)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: added)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isLoading)
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
        }
        .navigationTitle("Book Details")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            checkIfInCart()
        }
    }
    
    private func checkIfInCart() {
        added = cartItems.contains { $0.bookId == book.id }
    }
    
    private func addToCart() {
        guard let userId = authManager.userId else { return }
        
        isLoading = true
        
        Task {
            // Try regular method first (for books in database)
            var success = await DataService.shared.addToCart(
                userId: userId,
                bookId: book.id,
                quantity: 1
            )
            
            // If that fails, try with book details (for API books)
            if !success {
                print("[BOOK_DETAIL] Regular addToCart failed, trying with book details...")
                success = await DataService.shared.addToCartWithBook(
                    userId: userId,
                    book: book,
                    quantity: 1
                )
            }
            
            if success {
                // Reload cart
                let items = await DataService.shared.fetchCartItems(userId: userId)
                
                await MainActor.run {
                    self.cartItems = items
                    self.added = true
                    self.isLoading = false
                    
                    // Haptic feedback
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.success)
                    
                    // Reset after 3 seconds (longer for better UX)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                        withAnimation {
                            self.added = false
                        }
                    }
                }
            } else {
                await MainActor.run {
                    self.isLoading = false
                    
                    // Haptic feedback for error
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.error)
                }
            }
        }
    }
}

// MARK: - Info Row

struct InfoRow: View {
    let icon: String
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.purple)
                .frame(width: 24)
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
    }
}
