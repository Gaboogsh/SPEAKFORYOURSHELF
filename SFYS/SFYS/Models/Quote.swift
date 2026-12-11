//
//  Quote.swift
//  SFYS
//
//  Created by STUDENT on 9/18/25.
//

import Foundation
import SwiftData

@Model
final class Quote: Identifiable {
    var id: String
    var text: String
    var bookTitle: String
    
    init(id: String = UUID().uuidString, text: String, bookTitle: String) {
        self.id = id
        self.text = text
        self.bookTitle = bookTitle
    }
}
