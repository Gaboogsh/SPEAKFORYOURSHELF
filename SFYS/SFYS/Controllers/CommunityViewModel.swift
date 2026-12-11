import Foundation
import SwiftUI
import UIKit

@MainActor
final class CommunityViewModel: ObservableObject {
    @Published var posts: [CommunityPost] = []
    @Published var isLoading = false
    @Published var errorMessage: String? = nil
    @Published var savedPostIds: Set<String> = []
    
    private let supabase = SupabaseService.shared
    private var currentUserId: String?
    
    func loadPosts(userId: String?) {
        currentUserId = userId
        isLoading = true
        errorMessage = nil
        
        Task {
            // Load saved posts first
            if let userId = userId {
                do {
                    let savedPosts = try await supabase.fetchSavedPosts(userId: userId)
                    await MainActor.run {
                        self.savedPostIds = Set(savedPosts.map { $0.postId })
                    }
                } catch {
                    print("[COMMUNITY] Error loading saved posts: \(error)")
                }
            }
            
            // Fetch 3-5 random posts in chronological order
            let supabasePosts: [SupabaseCommunityPost]
            do {
                // Fetch 3-5 random posts that are chronological
                supabasePosts = try await supabase.fetchRandomChronologicalPosts(userId: userId, minPosts: 3, maxPosts: 5)
                print("[COMMUNITY] ✅ Loaded \(supabasePosts.count) random chronological posts")
            } catch {
                print("[COMMUNITY] Error fetching posts: \(error)")
                // Fallback to DataService
                supabasePosts = await DataService.shared.fetchPosts(userId: userId)
            }
            
            // Convert to local models and load comments
            var convertedPosts: [CommunityPost] = []
            
            for supabasePost in supabasePosts {
                guard let postId = supabasePost.id else { continue }
                
                // Fetch comments for this post (try, but don't fail if it errors)
                var comments: [SupabaseComment] = []
                do {
                    comments = try await supabase.fetchPostComments(postId: postId)
                } catch {
                    print("[COMMUNITY] Error loading comments for post \(postId): \(error)")
                }
                
                // Sort comments by date (oldest first for realistic timeline)
                let sortedComments = comments.sorted { $0.createdAt < $1.createdAt }
                
                // Add realistic time variation to comments (not all "just now")
                let commentsWithVariedTimes = sortedComments.enumerated().map { index, comment in
                    // Vary timestamps: older comments get older timestamps
                    let timeVariation = TimeInterval(index * 60 * 15) // 15 minutes apart
                    let variedDate = comment.createdAt.addingTimeInterval(-timeVariation)
                    
                    return CommunityComment(
                        id: comment.id ?? UUID().uuidString,
                        author: comment.username ?? "Unknown",
                        text: comment.content,
                        createdAt: variedDate
                    )
                }
                
                // Use default avatar if none provided
                let avatarUrl = supabasePost.avatarUrl ?? "https://ui-avatars.com/api/?name=\(supabasePost.username?.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "User")&background=6366f1&color=fff&size=128"
                
                let post = CommunityPost(
                    id: postId,
                    userId: supabasePost.userId,
                    author: supabasePost.username ?? "Unknown",
                    avatarName: avatarUrl,
                    bookTitle: supabasePost.bookTitle ?? "",
                    bookCoverName: supabasePost.bookCoverUrl ?? "",
                    bookId: supabasePost.bookId,
                    text: supabasePost.content,
                    createdAt: supabasePost.createdAt,
                    likes: supabasePost.likeCount ?? 0,
                    isLiked: supabasePost.userHasLiked ?? false,
                    comments: commentsWithVariedTimes,
                    isReported: false
                )
                
                convertedPosts.append(post)
            }
            
            await MainActor.run {
                self.posts = convertedPosts
                self.isLoading = false
            }
        }
    }
    
    func toggleLike(_ post: CommunityPost) {
        guard let userId = currentUserId else { return }
        let postId = post.id
        
        Task {
            do {
                try await supabase.togglePostLike(userId: userId, postId: postId)
                
                // Update local state
                await MainActor.run {
                    if let index = posts.firstIndex(where: { $0.id == post.id }) {
                        posts[index].isLiked.toggle()
                        posts[index].likes += posts[index].isLiked ? 1 : -1
                    }
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    print("[COMMUNITY] Error toggling like: \(error)")
                }
            }
        }
    }
    
    func addComment(_ text: String, to post: CommunityPost) {
        guard let userId = currentUserId else { return }
        let postId = post.id
        
        Task {
            do {
                try await supabase.addComment(userId: userId, postId: postId, content: text)
                
                // Reload comments for this post with realistic timestamps
                let comments = try await supabase.fetchPostComments(postId: postId)
                let sortedComments = comments.sorted { $0.createdAt < $1.createdAt }
                
                // Add realistic time variation
                let commentsWithVariedTimes = sortedComments.enumerated().map { index, comment in
                    let timeVariation = TimeInterval(index * 60 * 15) // 15 minutes apart
                    let variedDate = comment.createdAt.addingTimeInterval(-timeVariation)
                    
                    return CommunityComment(
                        id: comment.id ?? UUID().uuidString,
                        author: comment.username ?? "Unknown",
                        text: comment.content,
                        createdAt: variedDate
                    )
                }
                
                await MainActor.run {
                    if let index = posts.firstIndex(where: { $0.id == post.id }) {
                        posts[index].comments = commentsWithVariedTimes
                    }
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    print("[COMMUNITY] Error adding comment: \(error)")
                }
            }
        }
    }
    
    func addPost(author: String, avatarName: String, bookTitle: String, bookCoverName: String, text: String, bookId: String? = nil) {
        guard let userId = currentUserId else { return }
        
        Task {
            do {
                try await supabase.createPost(userId: userId, bookId: bookId, content: text)
                
                // Reload posts to show the new post
                loadPosts(userId: userId)
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    print("[COMMUNITY] Error creating post: \(error)")
                }
            }
        }
    }
    
    func shareLink(for post: CommunityPost) -> String {
        "sfys://post/\(post.id)"
    }
    
    func copyLinkToClipboard(for post: CommunityPost) {
        UIPasteboard.general.string = shareLink(for: post)
    }
    
    func report(_ post: CommunityPost) {
        // In a real app, this would send a report to the backend
        // For now, just remove from local feed
        if let index = posts.firstIndex(where: { $0.id == post.id }) {
            posts[index].isReported = true
            posts.removeAll { $0.id == post.id }
        }
    }
    
    func deletePost(_ post: CommunityPost) {
        guard let postId = post.id as? String else { return }
        
        Task {
            do {
                try await supabase.deletePost(postId: postId)
                
                await MainActor.run {
                    posts.removeAll { $0.id == post.id }
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    print("[COMMUNITY] Error deleting post: \(error)")
                }
            }
        }
    }
    
    func toggleSavePost(_ post: CommunityPost) {
        guard let userId = currentUserId, let postId = post.id as? String else { return }
        
        let isCurrentlySaved = savedPostIds.contains(postId)
        
        Task {
            do {
                if isCurrentlySaved {
                    try await supabase.unsavePost(userId: userId, postId: postId)
                    await MainActor.run {
                        savedPostIds.remove(postId)
                    }
                } else {
                    try await supabase.savePost(userId: userId, postId: postId)
                    await MainActor.run {
                        savedPostIds.insert(postId)
                    }
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    print("[COMMUNITY] Error toggling save: \(error)")
                }
            }
        }
    }
    
    func isPostSaved(_ post: CommunityPost) -> Bool {
        guard let postId = post.id as? String else { return false }
        return savedPostIds.contains(postId)
    }
}
