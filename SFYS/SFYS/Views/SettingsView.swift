import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var authManager: AuthManager
    @Environment(\.dismiss) var dismiss
    @State private var notificationsEnabled = true
    @State private var darkModeEnabled = false
    @State private var fontSize: Double = 16
    @State private var showEditProfile = false
    @State private var showHelp = false
    @State private var showAbout = false
    
    var body: some View {
        NavigationView {
            List {
                // Profile Section
                Section {
                    Button(action: { showEditProfile = true }) {
                        HStack {
                            Image(systemName: "person.circle.fill")
                                .foregroundColor(.blue)
                                .font(.title2)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Edit Profile")
                                    .font(.headline)
                                Text("Update your personal information")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.secondary)
                                .font(.caption)
                        }
                        .padding(.vertical, 4)
                    }
                } header: {
                    Text("Account")
                }
                
                // Reading Preferences
                Section {
                    Toggle(isOn: $notificationsEnabled) {
                        HStack {
                            Image(systemName: "bell.fill")
                                .foregroundColor(.orange)
                            Text("Push Notifications")
                        }
                    }
                    
                    // Removed dark mode toggle (system handles it)
                    // Removed font size (not implemented in reader yet)
                } header: {
                    Text("Preferences")
                } footer: {
                    Text("Adjust reading and display preferences")
                }
                
                // Support Section
                Section {
                    Button(action: { showHelp = true }) {
                        HStack {
                            Image(systemName: "questionmark.circle.fill")
                                .foregroundColor(.blue)
                            Text("Help & Support")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.secondary)
                                .font(.caption)
                        }
                    }
                    
                    Button(action: { showAbout = true }) {
                        HStack {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(.purple)
                            Text("About")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.secondary)
                                .font(.caption)
                        }
                    }
                    
                    Link(destination: URL(string: "https://example.com/privacy")!) {
                        HStack {
                            Image(systemName: "lock.shield.fill")
                                .foregroundColor(.green)
                            Text("Privacy Policy")
                            Spacer()
                            Image(systemName: "arrow.up.right.square")
                                .foregroundColor(.secondary)
                                .font(.caption)
                        }
                    }
                    
                    Link(destination: URL(string: "https://example.com/terms")!) {
                        HStack {
                            Image(systemName: "doc.text.fill")
                                .foregroundColor(.orange)
                            Text("Terms of Service")
                            Spacer()
                            Image(systemName: "arrow.up.right.square")
                                .foregroundColor(.secondary)
                                .font(.caption)
                        }
                    }
                } header: {
                    Text("Support")
                }
                
                // Danger Zone
                Section {
                    Button(role: .destructive, action: {
                        Task {
                            await authManager.signOut()
                            dismiss()
                        }
                    }) {
                        HStack {
                            Image(systemName: "arrow.right.square.fill")
                            Text("Sign Out")
                        }
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showEditProfile) {
                EditProfileView()
                    .environmentObject(authManager)
            }
            .sheet(isPresented: $showHelp) {
                HelpSupportView()
            }
            .sheet(isPresented: $showAbout) {
                AboutView()
            }
        }
    }
}

// MARK: - Edit Profile View

struct EditProfileView: View {
    @EnvironmentObject var authManager: AuthManager
    @Environment(\.dismiss) var dismiss
    @State private var username: String = ""
    @State private var fullName: String = ""
    @State private var bio: String = ""
    @State private var isLoading = false
    @State private var showSuccess = false
    @State private var showBackgroundPicker = false
    @State private var showAvatarPicker = false
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    // Avatar
                    Button(action: { showAvatarPicker = true }) {
                        HStack {
                            Text("Profile Picture")
                            Spacer()
                            if let avatarUrl = authManager.currentProfile?.avatarUrl,
                               !avatarUrl.isEmpty,
                               let url = URL(string: avatarUrl) {
                                AsyncImage(url: url) { phase in
                                    switch phase {
                                    case .empty:
                                        ProgressView()
                                    case .success(let image):
                                        image
                                            .resizable()
                                            .scaledToFill()
                                    case .failure:
                                        Image(systemName: "person.circle.fill")
                                            .foregroundColor(.gray)
                                    @unknown default:
                                        Image(systemName: "person.circle.fill")
                                            .foregroundColor(.gray)
                                    }
                                }
                                .frame(width: 50, height: 50)
                                .clipShape(Circle())
                            } else {
                                Image(systemName: "person.circle.fill")
                                    .foregroundColor(.gray)
                                    .font(.system(size: 50))
                            }
                            Image(systemName: "chevron.right")
                                .foregroundColor(.secondary)
                                .font(.caption)
                        }
                    }
                    
                    // Background
                    Button(action: { showBackgroundPicker = true }) {
                        HStack {
                            Text("Background Picture")
                            Spacer()
                            if let backgroundUrl = authManager.currentProfile?.backgroundUrl,
                               !backgroundUrl.isEmpty,
                               let url = URL(string: backgroundUrl) {
                                AsyncImage(url: url) { phase in
                                    switch phase {
                                    case .empty:
                                        ProgressView()
                                    case .success(let image):
                                        image
                                            .resizable()
                                            .scaledToFill()
                                    case .failure:
                                        Image(systemName: "photo.fill")
                                            .foregroundColor(.gray)
                                    @unknown default:
                                        Image(systemName: "photo.fill")
                                            .foregroundColor(.gray)
                                    }
                                }
                                .frame(width: 50, height: 30)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                            } else {
                                Image(systemName: "photo.fill")
                                    .foregroundColor(.gray)
                                    .font(.system(size: 30))
                            }
                            Image(systemName: "chevron.right")
                                .foregroundColor(.secondary)
                                .font(.caption)
                        }
                    }
                } header: {
                    Text("Profile Images")
                }
                
                Section {
                    TextField("Username", text: $username)
                    TextField("Full Name", text: $fullName)
                } header: {
                    Text("Personal Information")
                }
                
                Section {
                    TextEditor(text: $bio)
                        .frame(minHeight: 100)
                } header: {
                    Text("Bio")
                } footer: {
                    Text("Tell others about yourself")
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveProfile()
                    }
                    .disabled(isLoading)
                }
            }
            .onAppear {
                loadProfile()
            }
            .alert("Profile Updated", isPresented: $showSuccess) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Your profile has been updated successfully.")
            }
            .sheet(isPresented: $showAvatarPicker) {
                ImagePickerView(onImageSelected: { image in
                    uploadProfileImage(image)
                })
            }
            .sheet(isPresented: $showBackgroundPicker) {
                ImagePickerView(onImageSelected: { image in
                    uploadBackgroundImage(image)
                })
            }
        }
    }
    
    private func uploadProfileImage(_ image: UIImage) {
        guard let userId = authManager.userId else { return }
        
        Task {
            do {
                guard let imageData = image.jpegData(compressionQuality: 0.8) else { return }
                let base64String = imageData.base64EncodedString()
                let dataUrl = "data:image/jpeg;base64,\(base64String)"
                
                await authManager.updateProfile(
                    username: username.isEmpty ? nil : username,
                    fullName: fullName.isEmpty ? nil : fullName,
                    bio: bio.isEmpty ? nil : bio,
                    avatarUrl: dataUrl
                )
                
                await MainActor.run {
                    showSuccess = true
                }
            } catch {
                print("[EDIT_PROFILE] Error uploading image: \(error)")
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
                
                await authManager.updateProfile(
                    username: username.isEmpty ? nil : username,
                    fullName: fullName.isEmpty ? nil : fullName,
                    bio: bio.isEmpty ? nil : bio,
                    avatarUrl: nil,
                    backgroundUrl: dataUrl
                )
                
                await MainActor.run {
                    showSuccess = true
                }
            } catch {
                print("[EDIT_PROFILE] Error uploading background: \(error)")
            }
        }
    }
    
    private func loadProfile() {
        if let profile = authManager.currentProfile {
            username = profile.username
            fullName = profile.fullName ?? ""
            bio = profile.bio ?? ""
        }
    }
    
    private func saveProfile() {
        isLoading = true
        Task {
            await authManager.updateProfile(
                username: username.isEmpty ? nil : username,
                fullName: fullName.isEmpty ? nil : fullName,
                bio: bio.isEmpty ? nil : bio
            )
            await MainActor.run {
                isLoading = false
                showSuccess = true
            }
        }
    }
}

// MARK: - Help & Support View

struct HelpSupportView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // FAQ Section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Frequently Asked Questions")
                            .font(.title2)
                            .fontWeight(.bold)
                            .padding(.horizontal)
                        
                        FAQItem(
                            question: "How do I add books to my shelf?",
                            answer: "You can add books by browsing the Discover tab, searching for books, and tapping 'Add to Shelf' or purchasing them from the store."
                        )
                        
                        FAQItem(
                            question: "Can I read books offline?",
                            answer: "Yes! Once you add a book to your shelf, you can download it for offline reading. Tap on a book and select 'Download for Offline'."
                        )
                        
                        FAQItem(
                            question: "How do I save quotes?",
                            answer: "While reading a book, select any text and tap 'Save Quote'. You can also add notes to your quotes in the Notebook tab."
                        )
                        
                        FAQItem(
                            question: "Can I share my reading progress?",
                            answer: "Yes! You can share your reading progress, favorite quotes, and book recommendations in the Community tab."
                        )
                    }
                    
                    Divider()
                        .padding(.horizontal)
                    
                    // Contact Section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Need More Help?")
                            .font(.title2)
                            .fontWeight(.bold)
                            .padding(.horizontal)
                        
                        VStack(spacing: 12) {
                            ContactButton(
                                icon: "envelope.fill",
                                title: "Email Support",
                                subtitle: "support@sfys.app",
                                color: .blue
                            ) {
                                if let url = URL(string: "mailto:support@sfys.app") {
                                    UIApplication.shared.open(url)
                                }
                            }
                            
                            ContactButton(
                                icon: "message.fill",
                                title: "Live Chat",
                                subtitle: "Available 24/7",
                                color: .green
                            ) {
                                // Open live chat
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Help & Support")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - FAQ Item

struct FAQItem: View {
    let question: String
    let answer: String
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: { withAnimation { isExpanded.toggle() } }) {
                HStack {
                    Text(question)
                        .font(.headline)
                        .foregroundColor(.primary)
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(.secondary)
                        .font(.caption)
                }
            }
            .padding(.horizontal)
            
            if isExpanded {
                Text(answer)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.horizontal)
                    .padding(.top, 4)
            }
        }
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .padding(.horizontal)
    }
}

// MARK: - Contact Button

struct ContactButton: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(color)
                    .clipShape(Circle())
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
    }
}

// MARK: - About View

struct AboutView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // App Icon
                    Image(systemName: "book.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.purple)
                        .padding(.top, 40)
                    
                    // App Info
                    VStack(spacing: 8) {
                        Text("Speak for Your Shelf")
                            .font(.title)
                            .fontWeight(.bold)
                        Text("Version 1.0.0")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    // Description
                    Text("Speak for Your Shelf is a modern reading platform that combines digital books, community engagement, and text-to-speech technology. Discover new books, connect with readers, and enjoy reading in a whole new way.")
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                    
                    Divider()
                        .padding(.horizontal)
                    
                    // Credits
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Credits")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        CreditRow(title: "Developed by", value: "SFYS Team")
                        CreditRow(title: "Powered by", value: "Supabase & SwiftUI")
                        CreditRow(title: "Book Data", value: "Project Gutenberg")
                    }
                    
                    Spacer()
                }
                .padding()
            }
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Credit Row

struct CreditRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
        .padding(.horizontal)
    }
}

// MARK: - Image Picker View

struct ImagePickerView: UIViewControllerRepresentable {
    let onImageSelected: (UIImage) -> Void
    @Environment(\.dismiss) var dismiss
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        picker.allowsEditing = true
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePickerView
        
        init(_ parent: ImagePickerView) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let editedImage = info[.editedImage] as? UIImage {
                parent.onImageSelected(editedImage)
            } else if let originalImage = info[.originalImage] as? UIImage {
                parent.onImageSelected(originalImage)
            }
            parent.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

