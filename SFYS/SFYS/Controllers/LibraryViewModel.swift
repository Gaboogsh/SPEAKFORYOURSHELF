import Foundation
import SwiftUI

final class LibraryViewModel: ObservableObject {
    @Published var books: [Book] = SampleBooks.all
    @Published var filter: Filter = .all
    
    enum Filter: String, CaseIterable {
        case all = "All"
        case favourite = "Favourite"
        case finished = "Finished"
    }
    
    var filteredBooks: [Book] {
        switch filter {
        case .all: return books
        case .favourite: return books.filter { $0.isFavorite }
        case .finished: return books.filter { $0.isFinished }
        }
    }
    
    func toggleFavorite(_ book: Book) {
        if let idx = books.firstIndex(where: { $0.id == book.id }) {
            books[idx].isFavorite.toggle()
        }
    }
    
    func markFinished(_ book: Book) {
        if let idx = books.firstIndex(where: { $0.id == book.id }) {
            books[idx].isFinished = true
        }
    }
}
