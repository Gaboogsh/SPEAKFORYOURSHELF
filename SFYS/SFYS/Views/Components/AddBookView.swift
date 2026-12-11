import SwiftUI

struct AddBookView: View {
    @Environment(\.dismiss) var dismiss
    @State private var title = ""
    @State private var author = ""
    @State private var coverName = "cover_republic"
    @State private var content = ""
    
    var onAdd: (Book) -> Void
    
    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                TextField("Author", text: $author)
                TextField("Cover Asset Name", text: $coverName)
                TextEditor(text: $content)
                    .frame(height: 120)
            }
            .navigationTitle("Add Book")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let newBook = Book(title: title, author: author, coverName: coverName, content: content)
                        onAdd(newBook)
                        dismiss()
                    }
                }
            }
        }
    }
}
