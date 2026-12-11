import SwiftUI

struct QuoteCard: View {
    let quote: SupabaseQuote
    let onDelete: (() -> Void)?
    
    init(quote: SupabaseQuote, onDelete: (() -> Void)? = nil) {
        self.quote = quote
        self.onDelete = onDelete
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Quote Text
            Text("\"\(quote.quoteText)\"")
                .font(.body)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            Divider()
            
            // Book Info
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    if let book = quote.book {
                        Text(book.title)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Text("by \(book.author)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        Text("Unknown Book")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                if let onDelete = onDelete {
                    Button(action: onDelete) {
                        Image(systemName: "trash")
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            
            // Notes
            if let notes = quote.notes, !notes.isEmpty {
                Divider()
                Text("Notes:")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                Text(notes)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            // Date
            Text(formatDate(quote.createdAt))
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemGray6))
        )
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
