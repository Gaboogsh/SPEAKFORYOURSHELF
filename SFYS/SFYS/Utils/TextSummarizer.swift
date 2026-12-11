import Foundation

// MARK: - Text Summarization Utility
// Provides short summaries for discovery view and full descriptions for shelf

struct TextSummarizer {
    
    /// Generate a short summary (for discovery view)
    static func summarize(_ text: String, maxLength: Int = 150) -> String {
        guard text.count > maxLength else {
            return text
        }
        
        // Try to cut at sentence boundary
        let truncated = String(text.prefix(maxLength))
        if let lastPeriod = truncated.lastIndex(of: ".") {
            return String(truncated[..<truncated.index(after: lastPeriod)])
        }
        
        // If no period found, cut at word boundary
        if let lastSpace = truncated.lastIndex(of: " ") {
            return String(truncated[..<lastSpace]) + "..."
        }
        
        return truncated + "..."
    }
    
    /// Get full description (for shelf view)
    static func fullDescription(_ text: String) -> String {
        return text
    }
    
    /// Check if text needs summarization
    static func needsSummarization(_ text: String, maxLength: Int = 150) -> Bool {
        return text.count > maxLength
    }
}

