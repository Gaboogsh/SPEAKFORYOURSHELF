import SwiftUI

struct CommunityView: View {
    @StateObject private var vm = CommunityViewModel()
    @EnvironmentObject var authManager: AuthManager
    @State private var showComposer = false
    @State private var search = ""
    @State private var showToast = false
    @State private var toastText = ""
    @State private var showReportAlert = false
    @State private var postToReport: CommunityPost?
    @State private var selectedBookFromPost: SupabaseBook?
    @State private var cartItems: [SupabaseCartItem] = []
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                HStack {
                    TextField("Search posts, books, people…", text: $search)
                        .padding(10)
                        .background(Color(.systemGray6))
                        .cornerRadius(10)
                    Button { showComposer = true } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.title3)
                            .foregroundColor(.purple)
                    }
                }
                .padding(.horizontal)
                .padding(.top, 6)
                
                if vm.isLoading {
                    Spacer()
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Loading community posts...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.top, 8)
                    Spacer()
                } else if vm.posts.isEmpty && !vm.isLoading {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "person.3.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.gray.opacity(0.5))
                        Text("No posts yet")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Text("Be the first to share your thoughts!")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            ForEach(filteredPosts) { post in
                                CommunityPostCell(
                                    post: post,
                                    isOwnPost: post.userId == authManager.userId,
                                    onLike: { vm.toggleLike(post) },
                                    onComment: { text in vm.addComment(text, to: post) },
                                    onShare: {
                                        let link = vm.shareLink(for: post)
                                        toastText = "Copied: \(link)"
                                        withAnimation(.spring()) { showToast = true }
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
                                            withAnimation(.easeOut) { showToast = false }
                                        }
                                    },
                                    onCopyLink: {
                                        vm.copyLinkToClipboard(for: post)
                                        toastText = "Link copied"
                                        withAnimation(.spring()) { showToast = true }
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
                                            withAnimation(.easeOut) { showToast = false }
                                        }
                                    },
                                    onReport: {
                                        postToReport = post
                                        showReportAlert = true
                                    },
                                    onDelete: {
                                        vm.deletePost(post)
                                        toastText = "Post deleted"
                                        withAnimation(.spring()) { showToast = true }
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
                                            withAnimation(.easeOut) { showToast = false }
                                        }
                                    },
                                    onSave: {
                                        vm.toggleSavePost(post)
                                        toastText = vm.isPostSaved(post) ? "Post saved" : "Post unsaved"
                                        withAnimation(.spring()) { showToast = true }
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
                                            withAnimation(.easeOut) { showToast = false }
                                        }
                                    },
                                    isSaved: vm.isPostSaved(post),
                                    onBookTap: {
                                        showBookDetail(from: post)
                                    }
                                )
                                .transition(.opacity.combined(with: .move(edge: .top)))
                                .animation(.spring(), value: vm.posts)
                                .padding(.horizontal)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
            .navigationTitle("Community")
            .overlay(toastOverlay, alignment: .top)
            .alert("Report this post?", isPresented: $showReportAlert, presenting: postToReport) { p in
                Button("Cancel", role: .cancel) {}
                Button("Report", role: .destructive) {
                    vm.report(p)
                    toastText = "Post reported"
                    withAnimation(.spring()) { showToast = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
                        withAnimation(.easeOut) { showToast = false }
                    }
                }
            } message: { _ in
                Text("This will remove the post from your feed.")
            }
            .onAppear {
                if vm.posts.isEmpty {
                    vm.loadPosts(userId: authManager.userId)
                }
            }
            .refreshable {
                // Reload posts and refresh comments
                vm.loadPosts(userId: authManager.userId)
                // Small delay to ensure refresh completes
                try? await Task.sleep(nanoseconds: 500_000_000)
            }
        }
        .sheet(isPresented: $showComposer) {
            NewPostView(userId: authManager.userId) { author, avatar, bookTitle, coverName, text, bookId in
                vm.addPost(author: author, avatarName: avatar, bookTitle: bookTitle, bookCoverName: coverName, text: text, bookId: bookId)
            }
        }
        .sheet(item: $selectedBookFromPost) { book in
            BookDetailShopView(book: book, cartItems: $cartItems)
                .environmentObject(authManager)
        }
        .onAppear {
            loadCart()
        }
    }
    
    private var filteredPosts: [CommunityPost] {
        if search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return vm.posts }
        let q = search.lowercased()
        return vm.posts.filter {
            $0.text.lowercased().contains(q) ||
            $0.author.lowercased().contains(q) ||
            $0.bookTitle.lowercased().contains(q)
        }
    }
    
    private func toast(_ text: String) {
        toastText = text
        withAnimation(.spring()) { showToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
            withAnimation(.easeOut) { showToast = false }
        }
    }
    
    private func toast(linkCopied: String) {
        toast("Copied: \(linkCopied)")
    }
    
    private var toastOverlay: some View {
        Group {
            if showToast {
                Text(toastText)
                    .font(.caption.bold())
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .shadow(radius: 3, y: 2)
                    .padding(.top, 8)
            }
        }
        .animation(.easeInOut, value: showToast)
    }
    
    private func showBookDetail(from post: CommunityPost) {
        // Try to fetch the book by bookId first
        if let bookId = post.bookId {
            Task {
                do {
                    let book = try await SupabaseService.shared.fetchBookById(bookId: bookId)
                    if let book = book {
                        await MainActor.run {
                            selectedBookFromPost = book
                        }
                    } else {
                        // Book not found, create from post data
                        createBookFromPost(post: post)
                    }
                } catch {
                    // Book not found, create from post data
                    createBookFromPost(post: post)
                }
            }
        } else {
            // No bookId, create book from post data
            createBookFromPost(post: post)
        }
    }
    
    private func createBookFromPost(post: CommunityPost) {
        // Create a book object from post data
        let book = SupabaseBook(
            id: post.bookId ?? UUID().uuidString,
            title: post.bookTitle,
            author: "Unknown Author", // We don't have author in post
            description: nil,
            coverUrl: post.bookCoverName,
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
        selectedBookFromPost = book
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
}
