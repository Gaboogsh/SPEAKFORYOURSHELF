import SwiftUI

struct BookCardDetailed: View {
    @EnvironmentObject var vm: LibraryViewModel
    let book: Book
    @State private var showMenu = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                Image(book.coverName)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .shadow(radius: 4)
                
                VStack(spacing: 6) {
                    Button {
                        vm.toggleFavorite(book)
                    } label: {
                        Image(systemName: book.isFavorite ? "star.fill" : "star")
                            .foregroundColor(book.isFavorite ? .yellow : .white)
                            .padding(6)
                            .background(Color.black.opacity(0.5))
                            .clipShape(Circle())
                    }
                    
                    Menu {
                        Button("Remove", role: .destructive) {
                            vm.books.removeAll { $0.id == book.id }
                        }
                        Button("Mark as Finished") {}
                        Button("Share") {}
                    } label: {
                        Image(systemName: "ellipsis")
                            .rotationEffect(.degrees(90))
                            .foregroundColor(.white)
                            .padding(6)
                            .background(Color.black.opacity(0.5))
                            .clipShape(Circle())
                    }
                }
                .padding(8)
            }
            
            Text(book.title)
                .font(.subheadline).bold()
                .lineLimit(1)
            Text(book.author)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

