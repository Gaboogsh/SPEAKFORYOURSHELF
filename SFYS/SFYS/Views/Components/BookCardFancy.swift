import SwiftUI

struct BookCardFancy: View {
    @EnvironmentObject var vm: LibraryViewModel
    let book: Book
    var onOpen: () -> Void
    @State private var pressed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topTrailing) {
                Image(book.coverName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 160, height: 230)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(color: Color.black.opacity(0.15), radius: 6, x: 0, y: 4)
                    .scaleEffect(pressed ? 0.97 : 1)
                    .onTapGesture {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                            pressed = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                            pressed = false
                            onOpen()
                        }
                    }

                VStack(spacing: 10) {
                    Button {
                        withAnimation(.spring()) { vm.toggleFavorite(book) }
                    } label: {
                        Image(systemName: book.isFavorite ? "star.fill" : "star")
                            .foregroundColor(book.isFavorite ? .yellow : .white)
                            .padding(8)
                            .background(Color.black.opacity(0.4))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)

                    Menu {
                        Button(action: {
                            // Save quote action - will be handled by parent
                            NotificationCenter.default.post(name: NSNotification.Name("SaveQuoteFromShelf"), object: book)
                        }) {
                            Label("Save Quote", systemImage: "quote.bubble")
                        }
                        Button("Mark as Finished") { vm.markFinished(book) }
                        Button("Remove", role: .destructive) {
                            withAnimation(.spring()) {
                                vm.books.removeAll { $0.id == book.id }
                            }
                        }
                        Button("Share") {}
                    } label: {
                        Image(systemName: "ellipsis")
                            .rotationEffect(.degrees(90))
                            .foregroundColor(.white)
                            .padding(8)
                            .background(Color.black.opacity(0.4))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(10)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(book.title)
                    .font(.subheadline).bold()
                    .lineLimit(1)
                    .onTapGesture { onOpen() }
                Text(book.author)
                    .font(.caption)
                    .foregroundColor(.primary)
                    .onTapGesture { onOpen() }
            }
            .padding(.leading, 2)
        }
        .contentShape(Rectangle())
    }
}
