import SwiftUI
import UIKit

struct CommunityPostCell: View {
    let post: CommunityPost
    var isOwnPost: Bool = false
    var onLike: () -> Void
    var onComment: (String) -> Void
    var onShare: () -> Void
    var onCopyLink: () -> Void
    var onReport: () -> Void
    var onDelete: (() -> Void)? = nil
    var onSave: (() -> Void)? = nil
    var isSaved: Bool = false
    var onBookTap: (() -> Void)? = nil
    
    @State private var showAllText = false
    @State private var newComment = ""
    @State private var isExpandedComments = false
    @State private var showDeleteAlert = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                // Handle both URL strings and asset names
                Group {
                    if post.avatarName.hasPrefix("http://") || post.avatarName.hasPrefix("https://") {
                        AsyncImage(url: URL(string: post.avatarName)) { phase in
                            switch phase {
                            case .empty:
                                ProgressView()
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFill()
                            case .failure:
                                DefaultAvatarView(name: post.author)
                                    .frame(width: 40, height: 40)
                            @unknown default:
                                DefaultAvatarView(name: post.author)
                                    .frame(width: 40, height: 40)
                            }
                        }
                    } else if post.avatarName.hasPrefix("data:image") {
                        // Handle base64 data URLs
                        if let url = URL(string: post.avatarName),
                           let data = try? Data(contentsOf: url),
                           let image = UIImage(data: data) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                        } else {
                            DefaultAvatarView(name: post.author)
                                .frame(width: 40, height: 40)
                        }
                    } else {
                        DefaultAvatarView(name: post.author)
                            .frame(width: 40, height: 40)
                    }
                }
                .frame(width: 40, height: 40)
                .clipShape(Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(post.author).font(.subheadline.bold())
                    Text(timeAgo(post.createdAt))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Menu {
                    if let onSave = onSave {
                        Button(action: onSave) {
                            Label(isSaved ? "Unsave Post" : "Save Post", systemImage: isSaved ? "bookmark.slash" : "bookmark")
                        }
                    }
                    Button("Copy link") { onCopyLink() }
                    if isOwnPost, let onDelete = onDelete {
                        Button("Delete", role: .destructive) {
                            showDeleteAlert = true
                        }
                    } else {
                        Button("Report", role: .destructive) { onReport() }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .rotationEffect(.degrees(90))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .alert("Delete Post?", isPresented: $showDeleteAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    onDelete?()
                }
            } message: {
                Text("This action cannot be undone.")
            }
            
            HStack(alignment: .top, spacing: 12) {
                // Handle both URL strings and asset names
                Group {
                    if post.bookCoverName.hasPrefix("http://") || post.bookCoverName.hasPrefix("https://") {
                        AsyncImage(url: URL(string: post.bookCoverName)) { phase in
                            switch phase {
                            case .empty:
                                ProgressView()
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFill()
                            case .failure:
                                Image(systemName: "book.closed.fill")
                                    .foregroundColor(.gray)
                            @unknown default:
                                Image(systemName: "book.closed.fill")
                                    .foregroundColor(.gray)
                            }
                        }
                    } else {
                        Image(post.bookCoverName)
                            .resizable()
                            .scaledToFill()
                    }
                }
                .frame(width: 70, height: 100)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .shadow(radius: 2)
                .onTapGesture {
                    onBookTap?()
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(post.bookTitle)
                        .font(.subheadline).bold()
                    Text(post.text)
                        .font(.subheadline)
                        .lineSpacing(4)
                        .lineLimit(showAllText ? nil : 3)
                    Button(showAllText ? "Show less" : "Read more") {
                        withAnimation(.easeInOut) { showAllText.toggle() }
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.purple)
                }
            }
            
            HStack(spacing: 18) {
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { onLike() }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: post.isLiked ? "heart.fill" : "heart")
                            .foregroundColor(post.isLiked ? .red : .primary)
                            .scaleEffect(post.isLiked ? 1.15 : 1.0)
                        Text("\(post.likes)")
                            .font(.subheadline)
                    }
                }
                .buttonStyle(.plain)
                
                Button {
                    withAnimation(.spring()) { isExpandedComments.toggle() }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "bubble.right")
                        Text("\(post.comments.count)")
                            .font(.subheadline)
                    }
                }
                .buttonStyle(.plain)
                
                Button { onShare() } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrowshape.turn.up.right")
                        Text("Share").font(.subheadline)
                    }
                }
                .buttonStyle(.plain)
                
                if let onSave = onSave {
                    Button {
                        withAnimation(.spring()) { onSave() }
                    } label: {
                        Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                            .foregroundColor(isSaved ? .purple : .primary)
                            .scaleEffect(isSaved ? 1.15 : 1.0)
                    }
                    .buttonStyle(.plain)
                }
                
                Spacer()
            }
            
            if isExpandedComments {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(post.comments.suffix(3)) { c in
                        HStack(alignment: .top, spacing: 8) {
                            Circle()
                                .fill(Color.purple.opacity(0.15))
                                .frame(width: 26, height: 26)
                                .overlay(Text(String(c.author.prefix(1))).font(.caption.bold()).foregroundColor(.purple))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(c.author).font(.caption.bold())
                                Text(c.text).font(.caption).foregroundColor(.primary)
                            }
                            Spacer()
                            Text(timeAgo(c.createdAt)).font(.caption2).foregroundColor(.secondary)
                        }
                    }
                    HStack {
                        TextField("Add a comment…", text: $newComment)
                            .textFieldStyle(.roundedBorder)
                        Button {
                            let text = newComment.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !text.isEmpty else { return }
                            newComment = ""
                            withAnimation(.spring()) { onComment(text) }
                        } label: {
                            Image(systemName: "paperplane.fill")
                                .foregroundColor(.white)
                                .padding(8)
                                .background(Color.purple)
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.systemBackground)))
        .shadow(color: Color.black.opacity(0.06), radius: 6, x: 0, y: 3)
    }
    
    private func timeAgo(_ date: Date) -> String {
        let sec = Int(Date().timeIntervalSince(date))
        
        // More natural time formatting
        if sec < 30 { return "just now" }
        if sec < 60 { return "\(sec)s ago" }
        
        let m = sec / 60
        if m < 60 { 
            if m == 1 { return "1m ago" }
            return "\(m)m ago" 
        }
        
        let h = m / 60
        if h < 24 { 
            if h == 1 { return "1h ago" }
            return "\(h)h ago" 
        }
        
        let d = h / 24
        if d < 7 {
            if d == 1 { return "1d ago" }
            return "\(d)d ago"
        }
        
        let w = d / 7
        if w < 4 {
            if w == 1 { return "1w ago" }
            return "\(w)w ago"
        }
        
        let mo = d / 30
        if mo < 12 {
            if mo == 1 { return "1mo ago" }
            return "\(mo)mo ago"
        }
        
        let y = d / 365
        if y == 1 { return "1y ago" }
        return "\(y)y ago"
    }
}
