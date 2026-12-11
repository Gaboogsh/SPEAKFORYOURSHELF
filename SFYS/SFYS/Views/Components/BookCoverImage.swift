import SwiftUI

// MARK: - Book Cover Image Component
// Handles book cover images with fallbacks and beautiful loading states

struct BookCoverImage: View {
    let coverUrl: String?
    let title: String
    var width: CGFloat = 160
    var height: CGFloat = 230
    var cornerRadius: CGFloat = 14
    
    var body: some View {
        Group {
            if let urlString = coverUrl, !urlString.isEmpty, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        loadingPlaceholder
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        fallbackImage
                    @unknown default:
                        fallbackImage
                    }
                }
            } else {
                fallbackImage
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
    
    private var loadingPlaceholder: some View {
        ZStack {
            LinearGradient(
                colors: [Color.purple.opacity(0.3), Color.blue.opacity(0.3)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            ProgressView()
                .tint(.white)
        }
    }
    
    private var fallbackImage: some View {
        ZStack {
            LinearGradient(
                colors: [Color.purple.opacity(0.2), Color.blue.opacity(0.2)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            VStack(spacing: 8) {
                Image(systemName: "book.closed.fill")
                    .font(.system(size: min(width, height) * 0.3))
                    .foregroundColor(.purple.opacity(0.6))
                
                Text(title.prefix(1))
                    .font(.system(size: min(width, height) * 0.2, weight: .bold))
                    .foregroundColor(.purple.opacity(0.8))
            }
        }
    }
}

// MARK: - Featured Book Cover

struct FeaturedBookCover: View {
    let coverUrl: String?
    let title: String
    var height: CGFloat = 240
    
    var body: some View {
        Group {
            if let urlString = coverUrl, !urlString.isEmpty, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        featuredPlaceholder
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        featuredFallback
                    @unknown default:
                        featuredFallback
                    }
                }
            } else {
                featuredFallback
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
    
    private var featuredPlaceholder: some View {
        ZStack {
            LinearGradient(
                colors: [Color.purple.opacity(0.4), Color.blue.opacity(0.4)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            ProgressView()
                .scaleEffect(1.5)
                .tint(.white)
        }
    }
    
    private var featuredFallback: some View {
        ZStack {
            LinearGradient(
                colors: [Color.purple.opacity(0.3), Color.blue.opacity(0.3)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            VStack(spacing: 12) {
                Image(systemName: "book.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.white.opacity(0.7))
                
                Text(title)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
    }
}

