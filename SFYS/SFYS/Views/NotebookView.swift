import SwiftUI

struct NotebookView: View {
    @EnvironmentObject var vm: NotebookViewModel
    @EnvironmentObject var authManager: AuthManager
    @State private var quotes: [SupabaseQuote] = []
    @State private var userBooks: [SupabaseUserBook] = []
    @State private var isLoading = false
    @State private var showAddQuote = false
    @State private var selectedBook: SupabaseUserBook?
    @State private var showNoBooksAlert = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search Bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("Search quotes...", text: $vm.searchText)
                        .textFieldStyle(PlainTextFieldStyle())
                    
                    if !vm.searchText.isEmpty {
                        Button(action: { vm.searchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal)
                .padding(.top, 8)
                
                if isLoading {
                    Spacer()
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Loading your quotes...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.top, 8)
                    Spacer()
                } else if filteredQuotes.isEmpty {
                    Spacer()
                    VStack(spacing: 20) {
                        Image(systemName: "quote.bubble")
                            .font(.system(size: 60))
                            .foregroundColor(.gray.opacity(0.5))
                        Text(userBooks.isEmpty ? "No books in your library" : "No quotes yet")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Text(userBooks.isEmpty ? "Add books to your shelf to start saving quotes" : "Tap the + button to add your first quote")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                        
                        if !userBooks.isEmpty {
                            Button(action: { showAddQuote = true }) {
                                HStack {
                                    Image(systemName: "plus.circle.fill")
                                    Text("Add Quote")
                                }
                                .font(.headline)
                                .foregroundColor(.white)
                                .padding()
                                .background(Color.purple)
                                .cornerRadius(12)
                            }
                        }
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            ForEach(filteredQuotes) { quote in
                                QuoteCard(quote: quote) {
                                    deleteQuote(quote)
                                }
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Notebook")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { 
                        if !userBooks.isEmpty {
                            showAddQuote = true
                        } else {
                            // Show message that user needs books first
                            print("[NOTEBOOK] No books in library. Add books to your shelf first.")
                        }
                    }) {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(userBooks.isEmpty ? .gray : .purple)
                            .font(.title3)
                    }
                }
            }
            .onAppear {
                loadData()
            }
            .onChange(of: userBooks.isEmpty) { isEmpty in
                if isEmpty && !isLoading {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        showNoBooksAlert = true
                    }
                }
            }
            .alert("No Books in Library", isPresented: $showNoBooksAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("You need to add books to your shelf before you can save quotes. Browse the Discover tab to find books!")
            }
            .sheet(isPresented: $showAddQuote) {
                if !userBooks.isEmpty {
                    AddQuoteSheet(userBooks: userBooks) { book, quoteText, notes in
                        saveQuote(book: book, quoteText: quoteText, notes: notes)
                    }
                }
            }
        }
    }
    
    var filteredQuotes: [SupabaseQuote] {
        if vm.searchText.isEmpty {
            return quotes
        }
        return quotes.filter { quote in
            quote.quoteText.localizedCaseInsensitiveContains(vm.searchText) ||
            quote.book?.title.localizedCaseInsensitiveContains(vm.searchText) ?? false ||
            (quote.notes?.localizedCaseInsensitiveContains(vm.searchText) ?? false)
        }
    }
    
    private func loadData() {
        guard let userId = authManager.userId else { return }
        
        isLoading = true
        
        Task {
            // Load user's books (only owned books can have quotes)
            let books = await DataService.shared.fetchUserBooks(userId: userId)
            
            // Load user's quotes
            do {
                let userQuotes = try await SupabaseService.shared.fetchUserQuotes(userId: userId)
                await MainActor.run {
                    self.userBooks = books
                    self.quotes = userQuotes
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.userBooks = books
                    self.quotes = []
                    self.isLoading = false
                    print("[NOTEBOOK] Error loading quotes: \(error)")
                }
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
                
                // Reload quotes
                let userQuotes = try await SupabaseService.shared.fetchUserQuotes(userId: userId)
                
                await MainActor.run {
                    self.quotes = userQuotes
                    self.showAddQuote = false
                }
            } catch {
                print("[NOTEBOOK] Error saving quote: \(error)")
            }
        }
    }
    
    private func deleteQuote(_ quote: SupabaseQuote) {
        guard let quoteId = quote.id else { return }
        
        Task {
            do {
                try await SupabaseService.shared.deleteQuote(quoteId: quoteId)
                
                // Reload quotes
                if let userId = authManager.userId {
                    let userQuotes = try await SupabaseService.shared.fetchUserQuotes(userId: userId)
                    await MainActor.run {
                        self.quotes = userQuotes
                    }
                }
            } catch {
                print("[NOTEBOOK] Error deleting quote: \(error)")
            }
        }
    }
}

// MARK: - Add Quote Sheet

struct AddQuoteSheet: View {
    let userBooks: [SupabaseUserBook]
    let onSave: (SupabaseUserBook, String, String?) -> Void
    @Environment(\.dismiss) var dismiss
    
    @State private var selectedBook: SupabaseUserBook?
    @State private var quoteText = ""
    @State private var notes = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section("Select Book") {
                    Picker("Book", selection: $selectedBook) {
                        Text("Choose a book...").tag(nil as SupabaseUserBook?)
                        ForEach(userBooks, id: \.bookId) { book in
                            Text(book.book?.title ?? "Unknown Book")
                                .tag(book as SupabaseUserBook?)
                        }
                    }
                }
                
                Section("Quote") {
                    TextEditor(text: $quoteText)
                        .frame(minHeight: 100)
                }
                
                Section("Notes (Optional)") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 80)
                }
            }
            .navigationTitle("Add Quote")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let book = selectedBook, !quoteText.isEmpty {
                            onSave(book, quoteText, notes.isEmpty ? nil : notes)
                        }
                    }
                    .disabled(selectedBook == nil || quoteText.isEmpty)
                }
            }
        }
    }
}

// Note: SupabaseQuote already conforms to Identifiable in SupabaseModels.swift

// Make SupabaseUserBook Hashable for Picker
extension SupabaseUserBook: Hashable {
    public static func == (lhs: SupabaseUserBook, rhs: SupabaseUserBook) -> Bool {
        return lhs.bookId == rhs.bookId
    }
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(bookId)
    }
}
