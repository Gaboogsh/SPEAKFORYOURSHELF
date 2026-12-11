import Foundation
import SwiftData

@Model
final class Book: Identifiable {
    @Attribute(.unique) var id: String
    var title: String
    var author: String
    var coverName: String
    var content: String
    var isFavorite: Bool = false
    var isFinished: Bool = false
    
    init(id: String = UUID().uuidString, title: String, author: String, coverName: String, content: String) {
        self.id = id
        self.title = title
        self.author = author
        self.coverName = coverName
        self.content = content
    }
}
