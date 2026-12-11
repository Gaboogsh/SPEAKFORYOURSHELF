import Foundation
import SwiftUI
import Supabase

@MainActor
class AuthManager: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUser: User? = nil
    @Published var currentProfile: SupabaseProfile? = nil
    @Published var isLoading = false
    @Published var errorMessage: String? = nil
    
    private let supabase = SupabaseService.shared
    
    init() {
        checkAuthStatus()
    }
    
    func checkAuthStatus() {
        // Get current user and session
        currentUser = supabase.getCurrentUser()
        let session = supabase.getCurrentSession()
        
        // User is authenticated if we have both user and valid session
        isAuthenticated = currentUser != nil && session != nil
        
        print("[AUTH] Auth status - User: \(currentUser?.id.uuidString ?? "nil"), Session: \(session != nil ? "exists" : "nil"), Authenticated: \(isAuthenticated)")
        
        if let user = currentUser {
            Task {
                await loadUserProfile(userId: user.id.uuidString)
            }
        }
    }
    
    func signUp(email: String, password: String, username: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            try await supabase.signUp(email: email, password: password, username: username)
            
            // Wait a moment for the trigger to create the profile
            try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
            
            // Check if user is automatically signed in
            checkAuthStatus()
            
            // If not signed in automatically, sign them in manually
            if currentUser == nil {
                print("[AUTH] User not auto-signed in, signing in manually...")
                try await supabase.signIn(email: email, password: password)
                checkAuthStatus()
            }
            
            if let user = currentUser {
                print("[AUTH] ✅ User authenticated: \(user.id.uuidString)")
                
                // Update profile with username - use upsert which will create if needed
                try await supabase.updateProfile(
                    userId: user.id.uuidString,
                    username: username,
                    fullName: nil,
                    bio: nil,
                    avatarUrl: nil
                )
                await loadUserProfile(userId: user.id.uuidString)
                
                // Ensure authentication state is updated
                isAuthenticated = true
                print("[AUTH] ✅ Sign up complete, user is authenticated")
            } else {
                errorMessage = "Account created but failed to sign in. Please try signing in manually."
            }
        } catch {
            print("[AUTH] Sign up error: \(error)")
            print("[AUTH] Full error: \(String(describing: error))")
            
            // Check for specific Supabase error types
            let errorString = String(describing: error)
            let errorDesc = error.localizedDescription
            
            // Check for "user_already_exists" error code
            if errorString.contains("user_already_exists") || 
               errorString.contains("User already registered") ||
               errorDesc.contains("already registered") || 
               errorDesc.contains("already exists") {
                self.errorMessage = "This email is already registered. Please sign in instead."
            } else if errorDesc.contains("username") || errorDesc.contains("unique") || errorString.contains("username") {
                self.errorMessage = "Username already taken. Please choose a different username."
            } else if errorDesc.contains("email") || errorString.contains("email") {
                self.errorMessage = "Email already registered. Please sign in instead."
            } else {
                self.errorMessage = "Error creating account: \(errorDesc)"
            }
        }
        
        isLoading = false
    }
    
    func signIn(email: String, password: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            print("[AUTH] Attempting sign in for: \(email)")
            try await supabase.signIn(email: email, password: password)
            
            // Wait a moment for session to be established
            try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
            
            // Check authentication status - this will update isAuthenticated
            checkAuthStatus()
            
            // Double-check and ensure we have a user
            if let user = currentUser {
                print("[AUTH] ✅ Sign in successful: \(user.id.uuidString)")
                
                // Load profile
                await loadUserProfile(userId: user.id.uuidString)
                
                // Ensure authentication state is set (checkAuthStatus should have done this, but be explicit)
                if !isAuthenticated {
                    isAuthenticated = true
                    print("[AUTH] ✅ Explicitly set isAuthenticated to true")
                }
            } else {
                print("[AUTH] ⚠️ Sign in succeeded but no user found")
                errorMessage = "Sign in failed: Unable to retrieve user information"
                isAuthenticated = false
            }
        } catch {
            print("[AUTH] Sign in error: \(error)")
            print("[AUTH] Error details: \(String(describing: error))")
            errorMessage = "Sign in failed: \(error.localizedDescription)"
            isAuthenticated = false
        }
        
        isLoading = false
    }
    
    func signOut() async {
        isLoading = true
        
        do {
            try await supabase.signOut()
            currentUser = nil
            currentProfile = nil
            isAuthenticated = false
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    func loadUserProfile(userId: String) async {
        do {
            currentProfile = try await supabase.fetchProfile(userId: userId)
        } catch {
            print("Error loading user profile: \(error)")
        }
    }
    
    func updateProfile(username: String?, fullName: String?, bio: String?, avatarUrl: String? = nil, backgroundUrl: String? = nil) async {
        guard let user = currentUser else { return }
        
        isLoading = true
        
        do {
            try await supabase.updateProfile(
                userId: user.id.uuidString,
                username: username,
                fullName: fullName,
                bio: bio,
                avatarUrl: avatarUrl ?? currentProfile?.avatarUrl,
                backgroundUrl: backgroundUrl
            )
            await loadUserProfile(userId: user.id.uuidString)
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
}

// MARK: - Helper Extensions

extension AuthManager {
    var userId: String? {
        return currentUser?.id.uuidString
    }
    
    var displayName: String {
        return currentProfile?.fullName ?? currentProfile?.username ?? "User"
    }
    
    var username: String {
        return currentProfile?.username ?? "user"
    }
}
