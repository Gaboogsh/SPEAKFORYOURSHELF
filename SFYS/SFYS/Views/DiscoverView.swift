import SwiftUI

struct DiscoverView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var featuredBooks: [SupabaseBook] = []
    @State private var allBooks: [SupabaseBook] = []
    @State private var searchText = ""
    @State private var isLoading = false
    @State private var isSearchingAPI = false
    @State private var featuredIndex: Int = 0
    @State private var showCart = false
    @State private var cartItems: [SupabaseCartItem] = []
    @State private var selectedBook: SupabaseBook?
    @State private var apiSearchResults: [SupabaseBook] = []
    @State private var useAPI: Bool = true // Default to API
    @State private var selectedCategory: String? = nil
    
    var filteredBooks: [SupabaseBook] {
        if useAPI {
            // If searching, show API results, otherwise show popular books
            if !searchText.isEmpty || !apiSearchResults.isEmpty {
                return apiSearchResults
            }
            // If no search, show popular books from API
            return apiSearchResults.isEmpty ? [] : apiSearchResults
        } else {
            // Local mode - use database books
            if searchText.isEmpty {
                return allBooks
            }
            return allBooks.filter { book in
                book.title.localizedCaseInsensitiveContains(searchText) ||
                book.author.localizedCaseInsensitiveContains(searchText) ||
                (book.description?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                if isLoading && allBooks.isEmpty {
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.5)
                        Text("Discovering amazing books...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 24) {
                            // Featured Books Carousel
                            if !featuredBooks.isEmpty {
                                featuredCarousel
                                    .padding(.horizontal)
                            }
                            
                            // Search Bar
                            searchSection
                                .padding(.horizontal)
                            
                            // Categories Section
                            categoriesSection
                                .padding(.horizontal)
                            
                            // Books Grid
                            booksGrid
                                .padding(.horizontal)
                        }
                        .padding(.vertical)
                    }
                }
            }
            .navigationTitle("Discover 📖")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showCart = true }) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "cart.fill")
                                .foregroundColor(.white)
                                .font(.body)
                                .frame(width: 28, height: 28)
                                .background(Color.purple)
                                .clipShape(Circle())
                                .shadow(radius: 2, y: 1)
                            
                            if !cartItems.isEmpty {
                                Text("\(cartItems.count)")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(minWidth: 14, minHeight: 14)
                                    .padding(2)
                                    .background(Color.red)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.white, lineWidth: 1))
                                    .offset(x: 10, y: -10)
                            }
                        }
                    }
                }
            }
            .onAppear {
                loadCart()
                // Always load popular books from API on appear if in API mode
                Task {
                    if useAPI {
                        if apiSearchResults.isEmpty {
                            await loadPopularBooks()
                        }
                    } else {
                        await loadBooks()
                    }
                }
            }
            .refreshable {
                // Pull to refresh - reload books
                if useAPI {
                    await loadPopularBooks()
                } else {
                    await loadBooks()
                }
            }
            .sheet(isPresented: $showCart) {
                CartPageView()
                    .environmentObject(authManager)
            }
            .sheet(item: $selectedBook) { book in
                BookDetailShopView(book: book, cartItems: $cartItems)
                    .environmentObject(authManager)
            }
        }
    }
    
    // MARK: - Featured Carousel
    
    private var featuredCarousel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Featured Books")
                    .font(.title2)
                    .fontWeight(.bold)
                Spacer()
                Text("\(featuredIndex + 1) / \(featuredBooks.count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            TabView(selection: $featuredIndex) {
                ForEach(Array(featuredBooks.enumerated()), id: \.element.id) { index, book in
                    FeaturedBookCard(book: book) {
                        selectedBook = book
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .automatic))
            .frame(height: 280)
        }
    }
    
    // MARK: - Search Section
    
    private var searchSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Search Project Gutenberg")
                    .font(.headline)
                Spacer()
                // Toggle between API and Local (hidden by default, show as small button)
                Button(action: {
                    useAPI.toggle()
                    Task {
                        if useAPI && apiSearchResults.isEmpty {
                            await loadPopularBooks()
                        } else if !useAPI {
                            apiSearchResults = []
                            await loadBooks()
                        }
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: useAPI ? "globe" : "book.closed")
                        Text(useAPI ? "API" : "Local")
                    }
                    .font(.caption)
                    .foregroundColor(useAPI ? .blue : .secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(useAPI ? Color.blue.opacity(0.1) : Color(.systemGray6))
                    .cornerRadius(6)
                }
            }
            
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                    .font(.body)
                TextField("Search 77,000+ free books...", text: $searchText)
                    .textFieldStyle(PlainTextFieldStyle())
                    .font(.body)
                    .onSubmit {
                        if useAPI && !searchText.isEmpty {
                            searchAPI()
                        }
                    }
                    .onChange(of: searchText) { oldValue, newValue in
                        // Auto-search in API mode after user stops typing (debounce)
                        if useAPI && !newValue.isEmpty && newValue.count >= 3 {
                            // Small delay to avoid too many requests
                            Task {
                                try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
                                if searchText == newValue && useAPI {
                                    searchAPI()
                                }
                            }
                        } else if useAPI && newValue.isEmpty {
                            // Reload popular books when search is cleared
                            Task {
                                await loadPopularBooks()
                            }
                        }
                    }
                
                if isSearchingAPI {
                    ProgressView()
                        .scaleEffect(0.8)
                } else if !searchText.isEmpty {
                    Button(action: {
                        searchText = ""
                        selectedCategory = nil
                        if useAPI {
                            Task {
                                await loadPopularBooks()
                            }
                        }
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                }
                
                if useAPI && !searchText.isEmpty && !isSearchingAPI {
                    Button(action: { searchAPI() }) {
                        Image(systemName: "arrow.right.circle.fill")
                            .foregroundColor(.purple)
                            .font(.title3)
                    }
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
            
            // Info banner
            HStack {
                Image(systemName: "sparkles")
                    .foregroundColor(.blue)
                    .font(.caption)
                Text("Powered by Project Gutenberg - 77,000+ free books available")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 4)
        }
    }
    
    // MARK: - Categories Section
    
    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Browse by Category")
                    .font(.headline)
                Spacer()
                if useAPI {
                    Button(action: {
                        Task {
                            await loadPopularBooks()
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "sparkles")
                            Text("Popular Books")
                        }
                        .font(.caption)
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.blue)
                        .cornerRadius(8)
                    }
                }
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    CategoryChip(title: "All", icon: "books.vertical.fill", isSelected: selectedCategory == nil) {
                        selectedCategory = nil
                        searchText = ""
                        if useAPI {
                            Task {
                                await loadPopularBooks()
                            }
                        }
                    }
                    CategoryChip(title: "Philosophy", icon: "brain.head.profile", isSelected: selectedCategory == "Philosophy") {
                        selectedCategory = "Philosophy"
                        searchText = "Philosophy"
                        if useAPI {
                            searchAPI()
                        }
                    }
                    CategoryChip(title: "Fiction", icon: "book.closed.fill", isSelected: selectedCategory == "Fiction") {
                        selectedCategory = "Fiction"
                        searchText = "Fiction"
                        if useAPI {
                            searchAPI()
                        }
                    }
                    CategoryChip(title: "Romance", icon: "heart.fill", isSelected: selectedCategory == "Romance") {
                        selectedCategory = "Romance"
                        searchText = "Romance"
                        if useAPI {
                            searchAPI()
                        }
                    }
                    CategoryChip(title: "Mystery", icon: "magnifyingglass", isSelected: selectedCategory == "Mystery") {
                        selectedCategory = "Mystery"
                        searchText = "Mystery"
                        if useAPI {
                            searchAPI()
                        }
                    }
                    CategoryChip(title: "History", icon: "clock.fill", isSelected: selectedCategory == "History") {
                        selectedCategory = "History"
                        searchText = "History"
                        if useAPI {
                            searchAPI()
                        }
                    }
                }
                .padding(.horizontal, 4)
            }
        }
    }
    
    // MARK: - Books Grid
    
    private var booksGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(searchText.isEmpty ? (useAPI ? "Popular Books from Project Gutenberg" : "All Books") : (useAPI ? "Search Results" : "Search Results"))
                    .font(.headline)
                Spacer()
                if useAPI && !apiSearchResults.isEmpty {
                    Button(action: { importAllFromAPI() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "square.and.arrow.down")
                                .font(.caption2)
                            Text("Import All")
                                .font(.caption2)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.green)
                        .cornerRadius(6)
                    }
                }
            }
            
            if filteredBooks.isEmpty {
                VStack(spacing: 20) {
                    if isSearchingAPI {
                        ProgressView()
                            .scaleEffect(1.2)
                        Text("Searching...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    } else {
                        Image(systemName: "book.closed")
                            .font(.system(size: 60))
                            .foregroundColor(.gray.opacity(0.4))
                        Text("No books found")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Text(useAPI ? "Search Project Gutenberg for free books or tap 'Popular Books' to browse" : "Try a different search term")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 60)
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 20) {
                    ForEach(filteredBooks) { book in
                        BookCardShop(book: book, showImportButton: useAPI) {
                            selectedBook = book
                        } onImport: {
                            importBookToSupabase(book)
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Helper Functions
    
    private func loadBooks() async {
        await MainActor.run {
            isLoading = true
        }
        
        // Load featured books
        let featured = await DataService.shared.fetchFeaturedBooks()
        
        // Load all books
        let all = await DataService.shared.fetchBooks()
        
        await MainActor.run {
            self.featuredBooks = featured
            self.allBooks = all
            self.isLoading = false
            
            // Set random featured index
            if !featured.isEmpty {
                self.featuredIndex = Int.random(in: 0..<featured.count)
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
    
    private func searchAPI() {
        guard !searchText.isEmpty else { return }
        
        isSearchingAPI = true
        print("[DISCOVER] 🔍 Searching API for: \(searchText)")
        
        Task {
            do {
                let results = try await BookAPIService.shared.searchBooks(query: searchText)
                await MainActor.run {
                    self.apiSearchResults = results
                    self.isSearchingAPI = false
                    print("[DISCOVER] ✅ Found \(results.count) books from API")
                }
            } catch {
                await MainActor.run {
                    self.isSearchingAPI = false
                    print("[DISCOVER] ❌ Error searching API: \(error)")
                    // Show error to user
                    self.apiSearchResults = []
                }
            }
        }
    }
    
    private func loadPopularBooks() async {
        await MainActor.run {
            guard apiSearchResults.isEmpty || searchText.isEmpty else { return }
            
            isSearchingAPI = true
            searchText = ""
            selectedCategory = nil
        }
        print("[DISCOVER] 📚 Loading popular books from API...")
        
        do {
            let results = try await BookAPIService.shared.fetchPopularBooks(page: 1, limit: 32)
            await MainActor.run {
                self.apiSearchResults = results
                self.isSearchingAPI = false
                print("[DISCOVER] ✅ Loaded \(results.count) popular books from API")
            }
        } catch {
            await MainActor.run {
                self.isSearchingAPI = false
                print("[DISCOVER] ❌ Error loading popular books: \(error)")
                // Fallback to local books if API fails
                if self.apiSearchResults.isEmpty {
                    self.useAPI = false
                    Task {
                        await self.loadBooks()
                    }
                }
            }
        }
    }
    
    private func importBookToSupabase(_ book: SupabaseBook) {
        Task {
            // Import book to Supabase
            do {
                try await SupabaseService.shared.importBook(book)
                print("[DISCOVER] Successfully imported book: \(book.title)")
            } catch {
                print("[DISCOVER] Error importing book: \(error)")
            }
            
            // Reload books to show the new import
            await loadBooks()
        }
    }
    
    private func importAllFromAPI() {
        Task {
            for book in apiSearchResults {
                await importBookToSupabase(book)
            }
            // Reload books after import
            await loadBooks()
        }
    }
}

// MARK: - Featured Book Card

struct FeaturedBookCard: View {
    let book: SupabaseBook
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .bottomLeading) {
                // Book Cover
                FeaturedBookCover(coverUrl: book.coverUrl, title: book.title)
                .overlay(
                    LinearGradient(
                        colors: [.black.opacity(0.7), .black.opacity(0.3), .clear],
                        startPoint: .bottom,
                        endPoint: .top
                    )
                )
                
                // Book Info
                VStack(alignment: .leading, spacing: 8) {
                    Text("Featured")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.white.opacity(0.9))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.purple.opacity(0.8))
                        .clipShape(Capsule())
                    
                    Text(book.title)
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .lineLimit(2)
                    
                    Text("by \(book.author)")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.9))
                    
                    if let description = book.description {
                        // Show short summary in featured card
                        let shortSummary = TextSummarizer.summarize(description, maxLength: 100)
                        Text(shortSummary)
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                            .lineLimit(2)
                    }
                }
                .padding()
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Category Chip

struct CategoryChip: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption)
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(isSelected ? Color.purple : Color(.systemGray6))
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(20)
        }
    }
}

// MARK: - Book Card Shop

struct BookCardShop: View {
    let book: SupabaseBook
    var showImportButton: Bool = false
    let onTap: () -> Void
    var onImport: (() -> Void)? = nil
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                BookCoverImage(coverUrl: book.coverUrl, title: book.title)
                
                Text(book.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .lineLimit(2)
                    .foregroundColor(.primary)
                
                Text(book.author)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                
                // Show short summary in discovery
                if let description = book.description {
                    let shortSummary = TextSummarizer.summarize(description, maxLength: 80)
                    Text(shortSummary)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                
                HStack {
                    if book.isFree {
                        Text("FREE")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .foregroundColor(.green)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.2))
                            .cornerRadius(4)
                    } else {
                        Text("$\(String(format: "%.2f", book.price))")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.purple)
                    }
                    Spacer()
                    
                    if showImportButton, let onImport = onImport {
                        Button(action: onImport) {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(.blue)
                                .font(.caption)
                        }
                    }
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// Note: SupabaseBook already conforms to Identifiable in SupabaseModels.swift
