import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var authManager: AuthManager
    @StateObject private var library = LibraryViewModel()
    @StateObject private var notebook = NotebookViewModel()
    @State private var cartItems: [SupabaseCartItem] = []
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            CommunityView()
                .environmentObject(authManager)
                .tabItem {
                    Label("Community", systemImage: "bubble.left.and.bubble.right.fill")
                }
                .tag(0)
            
            ShelfView()
                .environmentObject(library)
                .environmentObject(authManager)
                .tabItem {
                    Label("Shelf", systemImage: "books.vertical.fill")
                }
                .tag(1)
            
            DiscoverView()
                .environmentObject(authManager)
                .tabItem {
                    Label("Discover", systemImage: "magnifyingglass")
                }
                .tag(2)
            
            NotebookView()
                .environmentObject(notebook)
                .environmentObject(authManager)
                .tabItem {
                    Label("Notebook", systemImage: "note.text")
                }
                .tag(3)
            
            ProfileView()
                .environmentObject(authManager)
                .tabItem {
                    Label("Profile", systemImage: "person.circle.fill")
                }
                .tag(4)
        }
        .tint(.purple)
        .onAppear {
            loadCart()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("SwitchToTab"))) { notification in
            if let tabIndex = notification.object as? Int {
                selectedTab = tabIndex
            }
        }
    }
    
    private func loadCart() {
        guard let userId = authManager.userId else { return }
        Task {
            let items = await DataService.shared.fetchCartItems(userId: userId)
            await MainActor.run {
                self.cartItems = items
            }
        }
    }
}
