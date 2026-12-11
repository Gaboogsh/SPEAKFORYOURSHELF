import SwiftUI

struct SaveQuoteSheet: View {
    let selectedText: String
    let book: Book
    let onSave: (String, String?) -> Void
    
    @State private var quoteText: String = ""
    @State private var notes: String = ""
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 20) {
                // Book Info
                HStack {
                    AsyncImage(url: URL(string: book.coverName)) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                    } placeholder: {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.gray.opacity(0.3))
                            .overlay(
                                Image(systemName: "book.closed")
                                    .foregroundColor(.gray)
                            )
                    }
                    .frame(width: 60, height: 80)
                    .cornerRadius(8)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(book.title)
                            .font(.headline)
                            .lineLimit(2)
                        Text(book.author)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                }
                .padding(.horizontal)
                
                // Quote Text
                VStack(alignment: .leading, spacing: 8) {
                    Text("Quote")
                        .font(.headline)
                    
                    TextEditor(text: $quoteText)
                        .frame(minHeight: 100)
                        .padding(8)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color(.systemGray4), lineWidth: 1)
                        )
                }
                .padding(.horizontal)
                
                // Notes
                VStack(alignment: .leading, spacing: 8) {
                    Text("Notes (Optional)")
                        .font(.headline)
                    
                    TextEditor(text: $notes)
                        .frame(minHeight: 80)
                        .padding(8)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color(.systemGray4), lineWidth: 1)
                        )
                }
                .padding(.horizontal)
                
                Spacer()
                
                // Save Button
                Button(action: saveQuote) {
                    Text("Save Quote")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(12)
                }
                .disabled(quoteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .padding(.horizontal)
                .padding(.bottom)
            }
            .navigationTitle("Save Quote")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(
                leading: Button("Cancel") { dismiss() }
            )
        }
        .onAppear {
            quoteText = selectedText
        }
    }
    
    private func saveQuote() {
        let trimmedQuote = quoteText.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedQuote.isEmpty else { return }
        
        onSave(trimmedQuote, trimmedNotes.isEmpty ? nil : trimmedNotes)
        dismiss()
    }
}

#Preview {
    SaveQuoteSheet(
        selectedText: "The only way to do great work is to love what you do.",
        book: Book(
            title: "Steve Jobs Biography",
            author: "Walter Isaacson",
            coverName: "steve_jobs_cover",
            content: "Sample content..."
        ),
        onSave: { quote, notes in
            print("Saved quote: \(quote)")
            if let notes = notes {
                print("With notes: \(notes)")
            }
        }
    )
}
