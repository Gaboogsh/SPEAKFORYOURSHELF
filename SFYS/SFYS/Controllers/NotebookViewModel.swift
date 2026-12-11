//
//  NotebookViewModel.swift
//  SFYS
//
//  Created by STUDENT on 9/18/25.
//

import SwiftUI

final class NotebookViewModel: ObservableObject {
    @Published var quotes: [Quote] = []
    @Published var searchText = ""
    
    var filteredQuotes: [Quote] {
        guard !searchText.isEmpty else { return quotes }
        return quotes.filter { $0.text.lowercased().contains(searchText.lowercased()) }
    }
    
    func addQuote(_ quote: Quote) {
        quotes.append(quote)
    }
}
