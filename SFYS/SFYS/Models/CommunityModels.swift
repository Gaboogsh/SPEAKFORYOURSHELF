import Foundation

struct CommunityComment: Identifiable, Hashable {
    let id: String
    let author: String
    let text: String
    let createdAt: Date
    
    init(id: String = UUID().uuidString, author: String, text: String, createdAt: Date = .init()) {
        self.id = id
        self.author = author
        self.text = text
        self.createdAt = createdAt
    }
}

struct CommunityPost: Identifiable, Hashable {
    let id: String
    var userId: String
    var author: String
    var avatarName: String
    var bookTitle: String
    var bookCoverName: String
    var bookId: String?
    var text: String
    var createdAt: Date
    var likes: Int
    var isLiked: Bool
    var comments: [CommunityComment]
    var isReported: Bool
    
    init(
        id: String = UUID().uuidString,
        userId: String = "",
        author: String,
        avatarName: String,
        bookTitle: String,
        bookCoverName: String,
        bookId: String? = nil,
        text: String,
        createdAt: Date = .init(),
        likes: Int = 0,
        isLiked: Bool = false,
        comments: [CommunityComment] = [],
        isReported: Bool = false
    ) {
        self.id = id
        self.userId = userId
        self.author = author
        self.avatarName = avatarName
        self.bookTitle = bookTitle
        self.bookCoverName = bookCoverName
        self.bookId = bookId
        self.text = text
        self.createdAt = createdAt
        self.likes = likes
        self.isLiked = isLiked
        self.comments = comments
        self.isReported = isReported
    }
}
