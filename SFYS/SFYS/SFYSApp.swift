//
//  SFYSApp.swift
//  SFYS
//
//  Created by STUDENT on 9/18/25.
//

import SwiftUI

@main
struct SFYSApp: App {
    @StateObject private var authManager = AuthManager()
    @StateObject private var library = LibraryViewModel()
    @StateObject private var notebook = NotebookViewModel()
    
    var body: some Scene {
        WindowGroup {
            Group {
                if authManager.isAuthenticated {
                    MainTabView()
                        .environmentObject(library)
                        .environmentObject(notebook)
                        .environmentObject(authManager)
                } else {
                    AuthView()
                        .environmentObject(authManager)
                }
            }
        }
    }
}
