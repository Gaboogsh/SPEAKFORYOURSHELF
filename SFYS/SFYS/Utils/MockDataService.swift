import Foundation
import SwiftUI

// MARK: - Mock Data Service
// This provides fallback data when Supabase is unavailable or has errors

class MockDataService {
    static let shared = MockDataService()
    
    private init() {}
    
    // MARK: - Mock Books with Images
    
    func getMockBooks() -> [SupabaseBook] {
        return [
            SupabaseBook(
                id: "mock-1",
                title: "Meditations",
                author: "Marcus Aurelius",
                description: "Personal reflections and philosophical thoughts of the Roman Emperor Marcus Aurelius. A timeless guide to Stoic philosophy and living a virtuous life.",
                coverUrl: "https://images.unsplash.com/photo-1544947950-fa07a98d237f?w=400",
                content: getMockBookContent("Meditations"),
                genre: "Philosophy",
                price: 0.0,
                isFree: true,
                isFeatured: true
            ),
            SupabaseBook(
                id: "mock-2",
                title: "The Republic",
                author: "Plato",
                description: "A Socratic dialogue about justice, the ideal state, and the nature of reality. One of the most influential works in Western philosophy.",
                coverUrl: "https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400",
                content: getMockBookContent("The Republic"),
                genre: "Philosophy",
                price: 0.0,
                isFree: true,
                isFeatured: true
            ),
            SupabaseBook(
                id: "mock-3",
                title: "Beyond Good and Evil",
                author: "Friedrich Nietzsche",
                description: "A bold critique of traditional morality and philosophical assumptions. Nietzsche challenges readers to rethink the foundations of knowledge and values.",
                coverUrl: "https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=400",
                content: getMockBookContent("Beyond Good and Evil"),
                genre: "Philosophy",
                price: 0.0,
                isFree: true,
                isFeatured: true
            ),
            SupabaseBook(
                id: "mock-4",
                title: "Pride and Prejudice",
                author: "Jane Austen",
                description: "A classic romance novel about Elizabeth Bennet and Mr. Darcy. One of the most beloved novels in English literature.",
                coverUrl: "https://images.unsplash.com/photo-1512820790803-83ca734da794?w=400",
                content: getMockBookContent("Pride and Prejudice"),
                genre: "Romance",
                price: 4.99,
                isFree: false,
                isFeatured: false
            ),
            SupabaseBook(
                id: "mock-5",
                title: "The Great Gatsby",
                author: "F. Scott Fitzgerald",
                description: "A story of decadence and excess in the Jazz Age. A masterpiece of American literature exploring the American Dream.",
                coverUrl: "https://images.unsplash.com/photo-1532012197267-da84d127e765?w=400",
                content: getMockBookContent("The Great Gatsby"),
                genre: "Fiction",
                price: 5.99,
                isFree: false,
                isFeatured: true
            ),
            SupabaseBook(
                id: "mock-6",
                title: "Frankenstein",
                author: "Mary Shelley",
                description: "The story of Victor Frankenstein and his monster. A groundbreaking work of science fiction and Gothic horror.",
                coverUrl: "https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400",
                content: getMockBookContent("Frankenstein"),
                genre: "Horror",
                price: 0.0,
                isFree: true,
                isFeatured: false
            ),
            SupabaseBook(
                id: "mock-7",
                title: "The Adventures of Sherlock Holmes",
                author: "Arthur Conan Doyle",
                description: "Classic detective stories featuring Sherlock Holmes and Dr. Watson. Masterful mysteries that showcase the power of observation.",
                coverUrl: "https://images.unsplash.com/photo-1543002588-bfa74002ed7e?w=400",
                content: getMockBookContent("Sherlock Holmes"),
                genre: "Mystery",
                price: 0.0,
                isFree: true,
                isFeatured: true
            ),
            SupabaseBook(
                id: "mock-8",
                title: "Tao Te Ching",
                author: "Laozi",
                description: "A brief but profound text of Daoist philosophy about harmony, simplicity, and alignment with the natural order.",
                coverUrl: "https://images.unsplash.com/photo-1506880018603-83d5b7b92a2a?w=400",
                content: getMockBookContent("Tao Te Ching"),
                genre: "Philosophy",
                price: 0.0,
                isFree: true,
                isFeatured: false
            )
        ]
    }
    
    func getMockBookContent(_ title: String) -> String {
        return """
        \(title) - Chapter 1
        
        This is a sample chapter from \(title). In a real implementation, this would contain the full text of the book. For now, this serves as placeholder content to demonstrate the reading functionality.
        
        The book explores various themes and ideas that have shaped human thought throughout history. Each chapter builds upon the previous, creating a comprehensive understanding of the subject matter.
        
        As you read through these pages, you'll discover insights and perspectives that challenge conventional thinking and open new avenues of exploration.
        
        The narrative weaves together complex ideas with clarity and precision, making even the most abstract concepts accessible to readers of all backgrounds.
        
        This is just the beginning of a journey through the pages of \(title), a work that continues to inspire and influence readers around the world.
        """
    }
    
    // MARK: - Mock Community Posts
    
    func getMockPosts() -> [SupabaseCommunityPost] {
        return [
            SupabaseCommunityPost(
                id: "post-1",
                userId: "user-1",
                username: "Alex",
                avatarUrl: "avatar_alex",
                bookId: "mock-1",
                bookTitle: "Meditations",
                bookCoverUrl: "https://images.unsplash.com/photo-1544947950-fa07a98d237f?w=400",
                content: "Just finished reading Meditations. The Stoic principles are so relevant today! What's your favorite quote?",
                likeCount: 12,
                userHasLiked: false,
                commentCount: 3
            ),
            SupabaseCommunityPost(
                id: "post-2",
                userId: "user-2",
                username: "Belson",
                avatarUrl: "avatar_belson",
                bookId: "mock-2",
                bookTitle: "The Republic",
                bookCoverUrl: "https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400",
                content: "The Allegory of the Cave still hits. What's your take on education vs comfort?",
                likeCount: 8,
                userHasLiked: true,
                commentCount: 2
            ),
            SupabaseCommunityPost(
                id: "post-3",
                userId: "user-3",
                username: "Jules",
                avatarUrl: "avatar_jules",
                bookId: "mock-3",
                bookTitle: "Beyond Good and Evil",
                bookCoverUrl: "https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=400",
                content: "Nietzsche's critique of morality is fascinating. Anyone else questioning their values after reading this?",
                likeCount: 15,
                userHasLiked: false,
                commentCount: 5
            )
        ]
    }
}

