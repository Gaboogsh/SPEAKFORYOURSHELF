//
//  AuthView.swift
//  SFYS
//
//  Created by STUDENT on 9/18/25.
//

import SwiftUI

struct AuthView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var isSignUp = false
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var username = ""
    @State private var showingError = false
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background gradient
                LinearGradient(
                    colors: [Color.blue.opacity(0.6), Color.purple.opacity(0.8)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 30) {
                        Spacer(minLength: 60)
                        
                        // App Logo and Title
                        VStack(spacing: 16) {
                            Image(systemName: "book.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.white)
                                .shadow(radius: 10)
                            
                            Text("Speak for Your Shelf")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                                .multilineTextAlignment(.center)
                            
                            Text("Discover, Read, Share")
                                .font(.headline)
                                .foregroundColor(.white.opacity(0.8))
                        }
                        
                        // Auth Form
                        VStack(spacing: 20) {
                            // Toggle between Sign In / Sign Up
                            Picker("Auth Mode", selection: $isSignUp) {
                                Text("Sign In").tag(false)
                                Text("Sign Up").tag(true)
                            }
                            .pickerStyle(SegmentedPickerStyle())
                            .padding(.horizontal)
                            
                            // Form Fields
                            VStack(spacing: 16) {
                                if isSignUp {
                                    AuthTextField(
                                        text: $username,
                                        placeholder: "Username",
                                        icon: "at"
                                    )
                                }
                                
                                AuthTextField(
                                    text: $email,
                                    placeholder: "Email",
                                    icon: "envelope.fill",
                                    keyboardType: .emailAddress
                                )
                                
                                AuthTextField(
                                    text: $password,
                                    placeholder: "Password",
                                    icon: "lock.fill",
                                    isSecure: true
                                )
                                
                                if isSignUp {
                                    AuthTextField(
                                        text: $confirmPassword,
                                        placeholder: "Confirm Password",
                                        icon: "lock.fill",
                                        isSecure: true
                                    )
                                }
                            }
                            .padding(.horizontal)
                            
                            // Submit Button
                            Button(action: handleAuth) {
                                HStack {
                                    if authManager.isLoading {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                            .scaleEffect(0.8)
                                    }
                                    
                                    Text(isSignUp ? "Create Account" : "Sign In")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.white.opacity(0.2))
                                .foregroundColor(.white)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.white.opacity(0.3), lineWidth: 1)
                                )
                            }
                            .disabled(authManager.isLoading || !isFormValid)
                            .padding(.horizontal)
                            
                            // Error Message
                            if let errorMessage = authManager.errorMessage {
                                Text(errorMessage)
                                    .foregroundColor(.red)
                                    .font(.caption)
                                    .padding(.horizontal)
                                    .multilineTextAlignment(.center)
                            }
                        }
                        .padding(.vertical, 30)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(.ultraThinMaterial)
                                .shadow(radius: 20)
                        )
                        .padding(.horizontal, 20)
                        
                        Spacer()
                    }
                }
            }
        }
        .alert("Authentication Error", isPresented: $showingError) {
            Button("OK") { }
        } message: {
            Text(authManager.errorMessage ?? "An error occurred")
        }
    }
    
    private var isFormValid: Bool {
        if isSignUp {
            return !email.isEmpty && 
                   !password.isEmpty && 
                   !username.isEmpty && 
                   password == confirmPassword &&
                   password.count >= 6
        } else {
            return !email.isEmpty && !password.isEmpty
        }
    }
    
    private func handleAuth() {
        Task {
            if isSignUp {
                await authManager.signUp(
                    email: email,
                    password: password,
                    username: username
                )
            } else {
                await authManager.signIn(email: email, password: password)
            }
            
            if authManager.errorMessage != nil {
                showingError = true
            }
        }
    }
}

struct AuthTextField: View {
    @Binding var text: String
    let placeholder: String
    let icon: String
    var keyboardType: UIKeyboardType = .default
    var isSecure: Bool = false
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.white.opacity(0.7))
                .frame(width: 20)
            
            if isSecure {
                SecureField(placeholder, text: $text)
                    .keyboardType(keyboardType)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            } else {
                TextField(placeholder, text: $text)
                    .keyboardType(keyboardType)
                    .autocapitalization(isSecure ? .none : .words)
                    .disableAutocorrection(true)
            }
        }
        .padding()
        .background(Color.white.opacity(0.2))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.3), lineWidth: 1)
        )
        .foregroundColor(.white)
    }
}

#Preview {
    AuthView()
        .environmentObject(AuthManager())
}
