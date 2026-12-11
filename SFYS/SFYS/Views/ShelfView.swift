import SwiftUI
import Combine

struct ShelfView: View {
    @EnvironmentObject var vm: LibraryViewModel
    @EnvironmentObject var authManager: AuthManager
    @State private var searchText = ""
    @State private var showAddBook = false
    @State private var showImportOptions = false
    @State private var pushedBook: Book?
    @State private var isLoading = false
    @State private var showAddQuote = false
    @State private var selectedBookForQuote: Book?
    @State private var userBooksForQuotes: [SupabaseUserBook] = []
    @State private var cancellables = Set<AnyCancellable>()
    private let columns = [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)]

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                HStack {
                    TextField("Search books...", text: $searchText)
                        .padding(10)
                        .background(Color(.systemGray6))
                        .cornerRadius(10)
                    Button(action: { showAddBook.toggle() }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundColor(.purple)
                    }
                }
                .padding(.horizontal)
                .padding(.top, 12)

                Picker("Filter", selection: $vm.filter) {
                    ForEach(LibraryViewModel.Filter.allCases, id: \.self) { Text($0.rawValue) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                // Main Content Area
                if isLoading {
                    Spacer()
                    VStack {
                        ProgressView()
                            .scaleEffect(1.2)
                        Text("Loading your library...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .padding(.top, 8)
                    }
                    Spacer()
                } else if filteredBooks.isEmpty {
                    // Empty State
                    EmptyShelfView {
                        showImportOptions = true
                    }
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 20) {
                            ForEach(filteredBooks) { book in
                                BookCardFancy(book: book) {
                                    pushedBook = book
                                }
                                .environmentObject(vm)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                    }
                }
            }
            .navigationTitle("My Shelf")
            .sheet(isPresented: $showAddBook) {
                AddBookView { newBook in
                    withAnimation(.spring()) {
                        vm.books.append(newBook)
                    }
                }
            }
            .sheet(isPresented: $showImportOptions) {
                ImportOptionsSheet(
                    onImportFile: { handleFileImport() },
                    onGoToStore: { 
                        // Navigate to store tab
                        showImportOptions = false
                    }
                )
            }
            .navigationDestination(item: $pushedBook) { book in
                ReaderView(book: book)
            }
            .sheet(isPresented: $showAddQuote) {
                if let book = selectedBookForQuote, !userBooksForQuotes.isEmpty {
                    // Find matching user book
                    if let userBook = userBooksForQuotes.first(where: { $0.book?.id == book.id }) {
                        AddQuoteSheet(userBooks: [userBook]) { userBook, quoteText, notes in
                            saveQuote(book: userBook, quoteText: quoteText, notes: notes)
                        }
                    }
                }
            }
            .onAppear {
                loadUserBooks()
                loadUserBooksForQuotes()
                
                // Listen for quote save notifications
                NotificationCenter.default.publisher(for: NSNotification.Name("SaveQuoteFromShelf"))
                    .sink { notification in
                        if let book = notification.object as? Book {
                            selectedBookForQuote = book
                            showAddQuote = true
                        }
                    }
                    .store(in: &cancellables)
            }
        }
    }
    
    private func loadUserBooksForQuotes() {
        guard let userId = authManager.userId else { return }
        
        Task {
            let books = await DataService.shared.fetchUserBooks(userId: userId)
            await MainActor.run {
                self.userBooksForQuotes = books
            }
        }
    }
    
    private func saveQuote(book: SupabaseUserBook, quoteText: String, notes: String?) {
        guard let userId = authManager.userId else { return }
        
        Task {
            do {
                try await SupabaseService.shared.saveQuote(
                    userId: userId,
                    bookId: book.bookId,
                    quoteText: quoteText,
                    pageNumber: nil,
                    notes: notes
                )
                await MainActor.run {
                    showAddQuote = false
                    selectedBookForQuote = nil
                }
            } catch {
                print("[SHELF] Error saving quote: \(error)")
            }
        }
    }

    var filteredBooks: [Book] {
        if searchText.isEmpty { return vm.filteredBooks }
        return vm.filteredBooks.filter {
            $0.title.lowercased().contains(searchText.lowercased()) ||
            $0.author.lowercased().contains(searchText.lowercased())
        }
    }
    
    // MARK: - Helper Functions
    
    private func loadUserBooks() {
        guard let userId = authManager.userId else { return }
        
        isLoading = true
        
        Task {
            let userBooks = await DataService.shared.fetchUserBooks(userId: userId)
            
            await MainActor.run {
                // Convert Supabase books to local Book models
                vm.books = userBooks.compactMap { userBook in
                    guard let supabaseBook = userBook.book else { return nil }
                    var book = Book.fromSupabaseBook(supabaseBook)
                    book.isFavorite = userBook.isFavorite
                    book.isFinished = userBook.isFinished
                    return book
                }
                isLoading = false
            }
        }
    }
    
    private func handleFileImport() {
        // Placeholder for file import functionality
        // In a real app, this would use DocumentPicker
        showImportOptions = false
        showAddBook = true
    }
}

// MARK: - Empty Shelf View

struct EmptyShelfView: View {
    let onAddBooks: () -> Void
    
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            
            // Empty shelf illustration
            VStack(spacing: 16) {
                Image(systemName: "books.vertical")
                    .font(.system(size: 80))
                    .foregroundColor(.gray.opacity(0.5))
                
                Text("Your shelf is empty")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text("Start building your digital library by adding books or exploring our store")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            
            // Action buttons
            VStack(spacing: 12) {
                Button(action: onAddBooks) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Books")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(12)
                }
                
                Button(action: onAddBooks) {
                    HStack {
                        Image(systemName: "magnifyingglass")
                        Text("Browse Store")
                    }
                    .font(.subheadline)
                    .foregroundColor(.blue)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                }
            }
            .padding(.horizontal, 40)
            
            Spacer()
        }
    }
}

// MARK: - Import Options Sheet

struct ImportOptionsSheet: View {
    let onImportFile: () -> Void
    let onGoToStore: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                VStack(spacing: 16) {
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 50))
                        .foregroundColor(.blue)
                    
                    Text("Add Books to Your Shelf")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text("Choose how you'd like to add books to your personal library")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)
                
                VStack(spacing: 16) {
                    // Import from file
                    Button(action: {
                        onImportFile()
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: "doc.badge.plus")
                                .font(.title2)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Import from File")
                                    .font(.headline)
                                Text("Upload EPUB, PDF, or TXT files")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    }
                    .foregroundColor(.primary)
                    
                    // Browse store
                    Button(action: {
                        onGoToStore()
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: "storefront")
                                .font(.title2)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Browse Store")
                                    .font(.headline)
                                Text("Discover free and paid books")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    }
                    .foregroundColor(.primary)
                    
                    // Add manually
                    Button(action: {
                        onImportFile() // This will show AddBookView
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: "plus.circle")
                                .font(.title2)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Add Manually")
                                    .font(.headline)
                                Text("Create a custom book entry")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    }
                    .foregroundColor(.primary)
                }
                .padding(.horizontal)
                
                Spacer()
            }
            .navigationTitle("Add Books")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(
                trailing: Button("Cancel") { dismiss() }
            )
        }
    }
}
