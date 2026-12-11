import SwiftUI

struct NewPostView: View {
    @Environment(\.dismiss) var dismiss
    let userId: String?
    @State private var author = "You"
    @State private var bookTitle = ""
    @State private var text = ""
    @State private var coverName = "cover_republic"
    @State private var userBooks: [SupabaseUserBook] = []
    @State private var selectedBook: SupabaseUserBook?
    @State private var isLoadingBooks = false
    @State private var showBookPicker = false
    
    let coverOptions = [
        "cover_republic",
        "cover_meditations",
        "cover_five_rings",
        "cover_maze_runner",
        "cover_nicomachean_ethics",
        "cover_beyond_good_and_evil",
        "cover_utilitarianism",
        "cover_disourse_on_method",
        "cover_tao_te_ching",
        "cover_confessions"
    ]
    
    var onCreate: (_ author: String, _ avatarName: String, _ bookTitle: String, _ coverName: String, _ text: String, _ bookId: String?) -> Void
    
    init(userId: String? = nil, onCreate: @escaping (String, String, String, String, String, String?) -> Void) {
        self.userId = userId
        self.onCreate = onCreate
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Book Selection Section
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Select Book").font(.caption).foregroundColor(.secondary)
                            Spacer()
                            if !userBooks.isEmpty {
                                Button(action: { showBookPicker = true }) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "books.vertical")
                                        Text("From Library")
                                    }
                                    .font(.caption)
                                    .foregroundColor(.purple)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.purple.opacity(0.1))
                                    .cornerRadius(6)
                                }
                            }
                        }
                        
                        if let selected = selectedBook, let book = selected.book {
                            // Show selected book
                            HStack(spacing: 12) {
                                AsyncImage(url: URL(string: book.coverUrl ?? "")) { phase in
                                    switch phase {
                                    case .empty:
                                        ProgressView()
                                    case .success(let image):
                                        image.resizable().scaledToFill()
                                    case .failure:
                                        Image(systemName: "book.closed.fill")
                                            .foregroundColor(.gray)
                                    @unknown default:
                                        Image(systemName: "book.closed.fill")
                                            .foregroundColor(.gray)
                                    }
                                }
                                .frame(width: 50, height: 70)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(book.title)
                                        .font(.subheadline.bold())
                                    Text("by \(book.author)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                
                                Spacer()
                                
                                Button(action: {
                                    selectedBook = nil
                                    bookTitle = ""
                                    coverName = "cover_republic"
                                }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(12)
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                            .onAppear {
                                bookTitle = book.title
                                coverName = book.coverUrl ?? "cover_republic"
                            }
                        } else {
                            TextField("e.g. The Republic", text: $bookTitle)
                                .padding(12)
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                        }
                    }
                    .padding(.horizontal)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Your Post").font(.caption).foregroundColor(.secondary)
                        TextField("Share a thought, question, highlight…", text: $text, axis: .vertical)
                            .lineLimit(6...12)
                            .padding(12)
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                    }
                    .padding(.horizontal)
                    
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Choose Cover").font(.caption).foregroundColor(.secondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(coverOptions, id: \.self) { option in
                                    ZStack {
                                        Image(option)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 90, height: 130)
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                            .shadow(radius: 2)
                                        if option == coverName {
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(Color.purple, lineWidth: 3)
                                        }
                                    }
                                    .onTapGesture { coverName = option }
                                }
                            }
                            .padding(.horizontal)
                        }
                        HStack(spacing: 12) {
                            Image(coverName)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 70, height: 100)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .shadow(radius: 2)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(bookTitle.isEmpty ? "Your Book Title" : bookTitle)
                                    .font(.subheadline.bold())
                                Text(text.isEmpty ? "Your post preview will appear here." : text)
                                    .font(.caption)
                                    .lineLimit(3)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.top, 8)
            }
            .navigationTitle("New Post")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Post") {
                        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
                        let title = bookTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !body.isEmpty, !title.isEmpty else { return }
                        let bookId = selectedBook?.bookId
                        onCreate(author, "avatar_you", title, coverName, body, bookId)
                        dismiss()
                    }
                    .disabled(bookTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                loadUserBooks()
            }
            .sheet(isPresented: $showBookPicker) {
                BookPickerView(userBooks: userBooks, selectedBook: $selectedBook)
            }
        }
    }
    
    private func loadUserBooks() {
        guard let userId = userId else { return }
        isLoadingBooks = true
        
        Task {
            let books = await DataService.shared.fetchUserBooks(userId: userId)
            await MainActor.run {
                self.userBooks = books
                self.isLoadingBooks = false
            }
        }
    }
}

// MARK: - Book Picker View

struct BookPickerView: View {
    let userBooks: [SupabaseUserBook]
    @Binding var selectedBook: SupabaseUserBook?
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            List {
                ForEach(userBooks, id: \.bookId) { userBook in
                    if let book = userBook.book {
                        Button(action: {
                            selectedBook = userBook
                            dismiss()
                        }) {
                            HStack(spacing: 12) {
                                AsyncImage(url: URL(string: book.coverUrl ?? "")) { phase in
                                    switch phase {
                                    case .empty:
                                        ProgressView()
                                    case .success(let image):
                                        image.resizable().scaledToFill()
                                    case .failure:
                                        Image(systemName: "book.closed.fill")
                                            .foregroundColor(.gray)
                                    @unknown default:
                                        Image(systemName: "book.closed.fill")
                                            .foregroundColor(.gray)
                                    }
                                }
                                .frame(width: 50, height: 70)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(book.title)
                                        .font(.subheadline.bold())
                                        .foregroundColor(.primary)
                                    Text("by \(book.author)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                
                                Spacer()
                                
                                if selectedBook?.bookId == userBook.bookId {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.purple)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .navigationTitle("Select Book")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
