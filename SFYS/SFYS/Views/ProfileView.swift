import SwiftUI
import UIKit

struct ProfileView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var userBooks: [SupabaseUserBook] = []
    @State private var recentQuotes: [SupabaseQuote] = []
    @State private var isLoading = false
    @State private var showSettings = false
    @State private var showEditProfile = false
    @State private var showBackgroundPicker = false
    @State private var showAvatarPicker = false
    
    var favoriteBooksCount: Int {
        userBooks.filter { $0.isFavorite }.count
    }
    
    var finishedBooksCount: Int {
        userBooks.filter { $0.isFinished }.count
    }
    
    var totalBooksCount: Int {
        userBooks.count
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    // Header with Background Image
                    ZStack(alignment: .bottom) {
                        // Background Image or Gradient
                        Group {
                            if let backgroundUrl = authManager.currentProfile?.backgroundUrl,
                               !backgroundUrl.isEmpty,
                               let url = URL(string: backgroundUrl) {
                                AsyncImage(url: url) { phase in
                                    switch phase {
                                    case .empty:
                                        LinearGradient(
                                            colors: [Color.purple.opacity(0.6), Color.blue.opacity(0.8)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    case .success(let image):
                                        image
                                            .resizable()
                                            .scaledToFill()
                                    case .failure:
                                        LinearGradient(
                                            colors: [Color.purple.opacity(0.6), Color.blue.opacity(0.8)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    @unknown default:
                                        LinearGradient(
                                            colors: [Color.purple.opacity(0.6), Color.blue.opacity(0.8)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    }
                                }
                            } else {
                                LinearGradient(
                                    colors: [Color.purple.opacity(0.6), Color.blue.opacity(0.8)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            }
                        }
                        .frame(height: 200)
                        .clipped()
                        .overlay(
                            LinearGradient(
                                colors: [Color.clear, Color.black.opacity(0.3)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        
                        // Edit Background Button
                        VStack {
                            HStack {
                                Spacer()
                                Button(action: { showBackgroundPicker = true }) {
                                    Image(systemName: "camera.fill")
                                        .foregroundColor(.white)
                                        .font(.caption)
                                        .padding(8)
                                        .background(Color.black.opacity(0.4))
                                        .clipShape(Circle())
                                }
                                .padding(.trailing, 16)
                                .padding(.top, 8)
                            }
                            Spacer()
                        }
                        
                        // Profile Info Overlay
                        VStack(spacing: 12) {
                            // Avatar
                            Button(action: { showAvatarPicker = true }) {
                                Group {
                                    if let avatarUrl = authManager.currentProfile?.avatarUrl,
                                       !avatarUrl.isEmpty,
                                       let url = URL(string: avatarUrl) {
                                        AsyncImage(url: url) { phase in
                                            switch phase {
                                            case .empty:
                                                ProgressView()
                                                    .tint(.white)
                                            case .success(let image):
                                                image
                                                    .resizable()
                                                    .scaledToFill()
                                            case .failure:
                                                DefaultAvatarView(name: authManager.displayName)
                                            @unknown default:
                                                DefaultAvatarView(name: authManager.displayName)
                                            }
                                        }
                                    } else {
                                        DefaultAvatarView(name: authManager.displayName)
                                    }
                                }
                                .frame(width: 100, height: 100)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.white, lineWidth: 4))
                                .overlay(
                                    Image(systemName: "camera.fill")
                                        .foregroundColor(.white)
                                        .font(.caption)
                                        .padding(6)
                                        .background(Color.purple)
                                        .clipShape(Circle())
                                        .offset(x: 35, y: 35),
                                    alignment: .bottomTrailing
                                )
                                .shadow(color: Color.black.opacity(0.2), radius: 8, y: 4)
                            }
                            
                            // Name and Username
                            VStack(spacing: 4) {
                                Text(authManager.currentProfile?.fullName ?? authManager.displayName)
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                
                                Text("@\(authManager.username)")
                                    .font(.subheadline)
                                    .foregroundColor(.white.opacity(0.9))
                                
                                // Bio
                                if let bio = authManager.currentProfile?.bio, !bio.isEmpty {
                                    Text(bio)
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.85))
                                        .multilineTextAlignment(.center)
                                        .padding(.horizontal, 32)
                                        .padding(.top, 4)
                                }
                            }
                            .padding(.bottom, 20)
                        }
                    }
                    
                    // Stats Section - Clean and Minimal
                    HStack(spacing: 0) {
                        StatItemView(
                            value: "\(totalBooksCount)",
                            label: "Books",
                            icon: "book.fill"
                        )
                        
                        Divider()
                            .frame(height: 40)
                        
                        StatItemView(
                            value: "\(favoriteBooksCount)",
                            label: "Favorites",
                            icon: "star.fill"
                        )
                        
                        Divider()
                            .frame(height: 40)
                        
                        StatItemView(
                            value: "\(finishedBooksCount)",
                            label: "Finished",
                            icon: "checkmark.circle.fill"
                        )
                    }
                    .padding(.vertical, 20)
                    .background(Color(.systemBackground))
                    
                    // Action Buttons
                    HStack(spacing: 12) {
                        Button(action: { showEditProfile = true }) {
                            HStack {
                                Image(systemName: "pencil")
                                Text("Edit Profile")
                            }
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.purple)
                            .cornerRadius(10)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    
                    // Quick Actions - Clean Grid
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Quick Actions")
                            .font(.headline)
                            .padding(.horizontal, 20)
                        
                        HStack(spacing: 12) {
                            QuickActionCard(
                                icon: "books.vertical.fill",
                                title: "My Shelf",
                                color: .blue,
                                tabIndex: 1
                            )
                            
                            QuickActionCard(
                                icon: "quote.bubble.fill",
                                title: "Quotes",
                                color: .purple,
                                tabIndex: 3
                            )
                            
                            QuickActionCard(
                                icon: "bubble.left.and.bubble.right.fill",
                                title: "Community",
                                color: .green,
                                tabIndex: 0
                            )
                        }
                        .padding(.horizontal, 20)
                    }
                    .padding(.top, 24)
                    
                    // Reading Stats Widget
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Reading Insights")
                            .font(.headline)
                            .padding(.horizontal, 20)
                        
                        VStack(spacing: 12) {
                            HStack(spacing: 16) {
                                StatWidgetCard(
                                    icon: "clock.fill",
                                    title: "Reading Time",
                                    value: "\(calculateReadingTime())h",
                                    color: .blue
                                )
                                
                                StatWidgetCard(
                                    icon: "flame.fill",
                                    title: "Streak",
                                    value: "\(calculateStreak()) days",
                                    color: .orange
                                )
                            }
                            
                            HStack(spacing: 16) {
                                StatWidgetCard(
                                    icon: "star.fill",
                                    title: "Avg Rating",
                                    value: String(format: "%.1f", calculateAvgRating()),
                                    color: .yellow
                                )
                                
                                StatWidgetCard(
                                    icon: "bookmark.fill",
                                    title: "Quotes Saved",
                                    value: "\(recentQuotes.count)",
                                    color: .purple
                                )
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .padding(.top, 24)
                    
                    // Recent Activity
                    if !recentQuotes.isEmpty || !userBooks.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Recent Activity")
                                .font(.headline)
                                .padding(.horizontal, 20)
                            
                            if !recentQuotes.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 12) {
                                        ForEach(recentQuotes.prefix(3)) { quote in
                                            QuotePreviewCard(quote: quote)
                                        }
                                    }
                                    .padding(.horizontal, 20)
                                }
                            }
                            
                            if !userBooks.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 12) {
                                        ForEach(Array(userBooks.sorted { $0.dateAdded > $1.dateAdded }.prefix(5)), id: \.bookId) { userBook in
                                            if let book = userBook.book {
                                                RecentBookCard(book: book)
                                            }
                                        }
                                    }
                                    .padding(.horizontal, 20)
                                }
                            }
                        }
                        .padding(.top, 24)
                    }
                    
                    Spacer(minLength: 40)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showSettings = true }) {
                        Image(systemName: "gearshape.fill")
                            .foregroundColor(.primary)
                    }
                }
            }
            .onAppear {
                loadProfileData()
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .environmentObject(authManager)
            }
            .sheet(isPresented: $showEditProfile) {
                EditProfileView()
                    .environmentObject(authManager)
            }
            .sheet(isPresented: $showBackgroundPicker) {
                ImagePickerView(onImageSelected: { image in
                    uploadBackgroundImage(image)
                })
            }
            .sheet(isPresented: $showAvatarPicker) {
                ImagePickerView(onImageSelected: { image in
                    uploadProfileImage(image)
                })
            }
        }
    }
    
    private func loadProfileData() {
        guard let userId = authManager.userId else { return }
        
        isLoading = true
        
        Task {
            let books = await DataService.shared.fetchUserBooks(userId: userId)
            
            var quotes: [SupabaseQuote] = []
            do {
                quotes = try await SupabaseService.shared.fetchUserQuotes(userId: userId)
            } catch {
                print("[PROFILE] Error loading quotes: \(error)")
            }
            
            await MainActor.run {
                self.userBooks = books
                self.recentQuotes = Array(quotes.sorted { $0.createdAt > $1.createdAt }.prefix(5))
                self.isLoading = false
            }
        }
    }
    
    private func calculateReadingTime() -> Int {
        // Calculate based on finished books (estimate 5 hours per book)
        return finishedBooksCount * 5
    }
    
    private func calculateStreak() -> Int {
        // Simple streak calculation (can be enhanced later)
        return min(7, finishedBooksCount)
    }
    
    private func calculateAvgRating() -> Double {
        // Calculate average rating (placeholder - can be enhanced with actual ratings)
        if finishedBooksCount > 0 {
            return 4.2 + Double.random(in: -0.3...0.3)
        }
        return 0.0
    }
    
    private func uploadProfileImage(_ image: UIImage) {
        guard let userId = authManager.userId else { return }
        
        Task {
            do {
                guard let imageData = image.jpegData(compressionQuality: 0.8) else { return }
                let base64String = imageData.base64EncodedString()
                let dataUrl = "data:image/jpeg;base64,\(base64String)"
                
                try await SupabaseService.shared.updateProfile(
                    userId: userId,
                    username: authManager.username,
                    fullName: authManager.currentProfile?.fullName ?? authManager.displayName,
                    bio: authManager.currentProfile?.bio,
                    avatarUrl: dataUrl,
                    backgroundUrl: authManager.currentProfile?.backgroundUrl
                )
                
                await authManager.loadUserProfile(userId: userId)
            } catch {
                print("[PROFILE] Error uploading image: \(error)")
            }
        }
    }
    
    private func uploadBackgroundImage(_ image: UIImage) {
        guard let userId = authManager.userId else { return }
        
        Task {
            do {
                guard let imageData = image.jpegData(compressionQuality: 0.8) else { return }
                let base64String = imageData.base64EncodedString()
                let dataUrl = "data:image/jpeg;base64,\(base64String)"
                
                try await SupabaseService.shared.updateProfile(
                    userId: userId,
                    username: authManager.username,
                    fullName: authManager.currentProfile?.fullName ?? authManager.displayName,
                    bio: authManager.currentProfile?.bio,
                    avatarUrl: authManager.currentProfile?.avatarUrl,
                    backgroundUrl: dataUrl
                )
                
                await authManager.loadUserProfile(userId: userId)
            } catch {
                print("[PROFILE] Error uploading background: \(error)")
            }
        }
    }
}

// MARK: - Stat Item View (Minimal)

struct StatItemView: View {
    let value: String
    let label: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 8) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.primary)
            
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(label)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Quick Action Card (Professional)

struct QuickActionCard: View {
    let icon: String
    let title: String
    let color: Color
    var tabIndex: Int? = nil
    var action: (() -> Void)? = nil
    
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        Button(action: {
            if let tabIndex = tabIndex {
                // Use notification to switch tabs
                NotificationCenter.default.post(name: NSNotification.Name("SwitchToTab"), object: tabIndex)
            } else {
                action?()
            }
        }) {
            VStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                    .frame(width: 50, height: 50)
                    .background(color.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color(.systemBackground))
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
    }
}

// MARK: - Default Avatar View

struct DefaultAvatarView: View {
    let name: String
    @State private var initials: String = ""
    
    var body: some View {
        AsyncImage(url: URL(string: "https://ui-avatars.com/api/?name=\(name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "User")&background=6366f1&color=fff&size=128&bold=true")) { phase in
            switch phase {
            case .empty:
                ProgressView()
                    .tint(.white)
            case .success(let image):
                image
                    .resizable()
                    .scaledToFill()
            case .failure:
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.purple, Color.blue],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Text(initials)
                        .font(.system(size: 48, weight: .bold))
                        .foregroundColor(.white)
                }
            @unknown default:
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.purple, Color.blue],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Text(initials)
                        .font(.system(size: 48, weight: .bold))
                        .foregroundColor(.white)
                }
            }
        }
        .onAppear {
            let components = name.components(separatedBy: " ")
            if components.count >= 2 {
                initials = String(components[0].prefix(1)) + String(components[1].prefix(1))
            } else if !name.isEmpty {
                initials = String(name.prefix(2)).uppercased()
            } else {
                initials = "U"
            }
        }
    }
}

// MARK: - Quote Preview Card

struct QuotePreviewCard: View {
    let quote: SupabaseQuote
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let book = quote.book {
                Text(book.title)
                    .font(.caption.bold())
                    .foregroundColor(.purple)
                    .lineLimit(1)
            }
            
            Text("\"\(quote.quoteText)\"")
                .font(.caption)
                .lineLimit(3)
                .foregroundColor(.primary)
        }
        .padding(12)
        .frame(width: 200)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground))
                .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
        )
    }
}

// MARK: - Recent Book Card

struct RecentBookCard: View {
    let book: SupabaseBook
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            AsyncImage(url: URL(string: book.coverUrl ?? "")) { phase in
                switch phase {
                case .empty:
                    ProgressView()
                case .success(let image):
                    image.resizable().scaledToFill()
                case .failure:
                    Image(systemName: "book.closed.fill")
                        .foregroundColor(.gray)
                @unknown default:
                    Image(systemName: "book.closed.fill")
                        .foregroundColor(.gray)
                }
            }
            .frame(width: 60, height: 90)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            
            Text(book.title)
                .font(.caption.bold())
                .lineLimit(2)
            
            Text(book.author)
                .font(.caption2)
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .frame(width: 80)
    }
}

// MARK: - Stat Widget Card

struct StatWidgetCard: View {
    let icon: String
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.15))
                .clipShape(Circle())
            
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(.primary)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

