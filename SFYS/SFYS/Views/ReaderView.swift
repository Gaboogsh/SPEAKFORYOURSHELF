import SwiftUI
import AVFoundation
import UIKit

struct ReaderView: View {
    let book: Book
    @State private var mode: Mode = .pages
    @State private var currentPage = 0
    @State private var pages: [String] = []
    @State private var fullContent: String = ""
    @State private var selectedText: String = ""
    @State private var selectedTextRange: NSRange?
    @State private var showingQuoteSheet = false
    @State private var isLoadingContent = false
    @State private var loadingProgress: Double = 0.0
    @StateObject private var tts = SpeechReader()
    @EnvironmentObject var authManager: AuthManager
    @State private var readingProgress: Double = 0.0
    @State private var ttsStartPosition: Int = 0
    @State private var isPageTurning = false
    
    enum Mode: String, CaseIterable { case pages = "Pages", scroll = "Scroll" }
    
    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                VStack(alignment: .leading, spacing: 4) {
                    Text(book.title)
                        .font(.headline)
                        .fontWeight(.bold)
                    Text(book.author)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
                
                // Mode Picker
                Picker("Mode", selection: $mode) {
                    ForEach(Mode.allCases, id: \.self) { Text($0.rawValue) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)
                .onChange(of: mode) { oldValue, newValue in
                    // Stop TTS when switching modes
                    if tts.isSpeaking || tts.isPaused {
                        tts.stop()
                    }
                }
                
                // Loading Indicator
                if isLoadingContent {
                    Spacer()
                    VStack(spacing: 20) {
                        ProgressView(value: loadingProgress)
                            .progressViewStyle(LinearProgressViewStyle(tint: .purple))
                            .frame(width: 200)
                            .scaleEffect(1.2)
                        
                        VStack(spacing: 8) {
                            Text("Loading book content...")
                                .font(.headline)
                                .foregroundColor(.primary)
                            Text("\(Int(loadingProgress * 100))%")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                }
                // Reading Content
                else if mode == .pages {
                    if !pages.isEmpty {
                        TabView(selection: $currentPage) {
                            ForEach(Array(pages.enumerated()), id: \.offset) { index, text in
                                PageView(
                                    text: text,
                                    pageNumber: index + 1,
                                    totalPages: pages.count,
                                    selectedText: $selectedText,
                                    selectedRange: $selectedTextRange,
                                    onTextTapped: { position in
                                        startReadingFromPosition(position, inPage: index)
                                    }
                                )
                                .tag(index)
                            }
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                        .animation(.easeInOut(duration: 0.3), value: currentPage)
                        .onChange(of: currentPage) { oldValue, newValue in
                            // Stop TTS when page changes
                            if tts.isSpeaking || tts.isPaused {
                                tts.stop()
                            }
                            saveReadingProgress()
                            
                            // Haptic feedback for page turn
                            let generator = UIImpactFeedbackGenerator(style: .light)
                            generator.impactOccurred()
                        }
                        .gesture(
                            DragGesture(minimumDistance: 50)
                                .onEnded { value in
                                    if value.translation.width > 100 && currentPage > 0 {
                                        withAnimation {
                                            currentPage -= 1
                                        }
                                    } else if value.translation.width < -100 && currentPage < pages.count - 1 {
                                        withAnimation {
                                            currentPage += 1
                                        }
                                    }
                                }
                        )
                        
                        // Page Info
                        HStack {
                            Button(action: {
                                if currentPage > 0 {
                                    withAnimation {
                                        currentPage -= 1
                                    }
                                }
                            }) {
                                Image(systemName: "chevron.left")
                                    .foregroundColor(currentPage > 0 ? .purple : .gray)
                                    .font(.title3)
                            }
                            .disabled(currentPage == 0)
                            
                            Spacer()
                            
                            Text("Page \(currentPage + 1) of \(pages.count)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Spacer()
                            
                            Button(action: {
                                if currentPage < pages.count - 1 {
                                    withAnimation {
                                        currentPage += 1
                                    }
                                }
                            }) {
                                Image(systemName: "chevron.right")
                                    .foregroundColor(currentPage < pages.count - 1 ? .purple : .gray)
                                    .font(.title3)
                            }
                            .disabled(currentPage == pages.count - 1)
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Color(.systemGray6))
                    } else {
                        Spacer()
                        VStack(spacing: 16) {
                            Image(systemName: "book.closed")
                                .font(.system(size: 60))
                                .foregroundColor(.gray)
                            Text("No content available")
                                .font(.headline)
                                .foregroundColor(.secondary)
                            Text("This book's content could not be loaded.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                    }
                } else {
                    // Scroll Mode
                    if !fullContent.isEmpty {
                        ScrollViewReader { proxy in
                            ScrollView {
                                ClickableTextView(
                                    text: fullContent,
                                    selectedText: $selectedText,
                                    selectedRange: $selectedTextRange,
                                    onTextTapped: { position in
                                        startReadingFromPosition(position, inFullText: true)
                                    }
                                )
                                .id("content")
                            }
                            .onAppear {
                                // Scroll to saved position if available
                                if readingProgress > 0 {
                                    proxy.scrollTo("content", anchor: .top)
                                }
                            }
                        }
                    } else {
                        Spacer()
                        VStack(spacing: 16) {
                            Image(systemName: "book.closed")
                                .font(.system(size: 60))
                                .foregroundColor(.gray)
                            Text("No content available")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                    }
                }
                
                // TTS Controls
                VStack(spacing: 12) {
                    // Selected Text Actions
                    if !selectedText.isEmpty {
                        HStack(spacing: 12) {
                            Button(action: { speakSelectedText() }) {
                                HStack {
                                    Image(systemName: "speaker.wave.2.fill")
                                    Text("Read Selection")
                                }
                                .font(.subheadline)
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(
                                    LinearGradient(
                                        colors: [Color.green, Color.green.opacity(0.8)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(10)
                            }
                            
                            Button(action: { showingQuoteSheet = true }) {
                                HStack {
                                    Image(systemName: "quote.bubble.fill")
                                    Text("Save Quote")
                                }
                                .font(.subheadline)
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(
                                    LinearGradient(
                                        colors: [Color.orange, Color.orange.opacity(0.8)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(10)
                            }
                            
                            Button(action: { 
                                selectedText = ""
                                selectedTextRange = nil
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                                    .font(.title3)
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    Divider()
                    
                    // Main TTS Controls
                    VStack(spacing: 12) {
                        // Position indicator
                        if tts.isSpeaking || tts.isPaused {
                            HStack {
                                Image(systemName: "waveform")
                                    .foregroundColor(.purple)
                                    .font(.caption)
                                Text("Reading from position \(ttsStartPosition + 1)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                if tts.totalLength > 0 {
                                    ProgressView(value: Double(tts.currentPosition), total: Double(tts.totalLength))
                                        .frame(width: 120)
                                        .tint(.purple)
                                }
                            }
                            .padding(.horizontal)
                        }
                        
                        HStack(spacing: 24) {
                            // Play/Pause Button
                            Button(action: { playCurrentPage() }) {
                                HStack(spacing: 10) {
                                    Image(systemName: tts.isSpeaking ? "pause.circle.fill" : tts.isPaused ? "play.circle.fill" : "play.circle.fill")
                                        .font(.title)
                                    Text(tts.isSpeaking ? "Pause" : tts.isPaused ? "Resume" : "Play")
                                        .font(.headline)
                                }
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 12)
                                .background(
                                    LinearGradient(
                                        colors: [Color.blue, Color.blue.opacity(0.8)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(12)
                                .shadow(color: Color.blue.opacity(0.3), radius: 4, y: 2)
                            }
                            
                            // Stop Button
                            Button(action: { 
                                tts.stop()
                                ttsStartPosition = 0
                            }) {
                                HStack(spacing: 10) {
                                    Image(systemName: "stop.circle.fill")
                                        .font(.title)
                                    Text("Stop")
                                        .font(.headline)
                                }
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 12)
                                .background(
                                    LinearGradient(
                                        colors: [Color.red, Color.red.opacity(0.8)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(12)
                                .shadow(color: Color.red.opacity(0.3), radius: 4, y: 2)
                            }
                            
                            Spacer()
                            
                            // Speed Control
                            VStack(spacing: 6) {
                                Text("Speed")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(.secondary)
                                HStack(spacing: 8) {
                                    Text("0.5x")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                    Slider(value: $tts.rate, in: 0.35...0.8) {
                                        Text("Speed")
                                    }
                                    .frame(width: 100)
                                    .tint(.purple)
                                    Text("1.0x")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical, 12)
                .background(Color(.systemGray6))
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            loadBookContent()
            loadReadingProgress()
        }
        .onDisappear {
            saveReadingProgress()
            tts.stop()
        }
        .sheet(isPresented: $showingQuoteSheet) {
            SaveQuoteSheet(
                selectedText: selectedText,
                book: book,
                onSave: { quote, notes in
                    saveQuote(text: quote, notes: notes)
                }
            )
        }
    }
    
    // MARK: - Helper Functions
    
    private func loadBookContent() {
        // Check if content needs to be loaded
        if book.content.contains("Loading book content") || book.content.isEmpty || book.content.count < 100 {
            isLoadingContent = true
            loadingProgress = 0.0
            
            Task {
                do {
                    // Try to get from Supabase first
                    if let supabaseBook = try? await SupabaseService.shared.fetchBookById(bookId: book.id),
                       let content = supabaseBook.content, !content.isEmpty, content.count > 100 {
                        await MainActor.run {
                            loadingProgress = 0.5
                        }
                        
                        await MainActor.run {
                            self.fullContent = content
                            self.pages = paginateText(content, limit: 1200)
                            self.isLoadingContent = false
                            self.loadingProgress = 1.0
                            print("[READER] ✅ Loaded \(content.count) characters from Supabase, \(pages.count) pages")
                        }
                        return
                    }
                    
                    // Try to get Gutenberg ID and fetch content
                    if let supabaseBook = try? await SupabaseService.shared.fetchBookById(bookId: book.id),
                       let gutenbergId = supabaseBook.gutenbergId {
                        await MainActor.run {
                            loadingProgress = 0.3
                        }
                        
                        print("[READER] 📚 Fetching content for Gutenberg ID: \(gutenbergId)")
                        let content = try await BookAPIService.shared.fetchBookContent(gutendexId: gutenbergId)
                        
                        await MainActor.run {
                            loadingProgress = 0.8
                        }
                        
                        // Save content to Supabase for future use
                        var updatedBook = supabaseBook
                        updatedBook = SupabaseBook(
                            id: supabaseBook.id,
                            title: supabaseBook.title,
                            author: supabaseBook.author,
                            description: supabaseBook.description,
                            coverUrl: supabaseBook.coverUrl,
                            content: content,
                            isbn: supabaseBook.isbn,
                            publicationYear: supabaseBook.publicationYear,
                            genre: supabaseBook.genre,
                            language: supabaseBook.language,
                            price: supabaseBook.price,
                            isFree: supabaseBook.isFree,
                            gutenbergId: supabaseBook.gutenbergId,
                            openlibraryId: supabaseBook.openlibraryId,
                            isFeatured: supabaseBook.isFeatured,
                            createdAt: supabaseBook.createdAt
                        )
                        
                        // Update in database
                        try? await SupabaseService.shared.importBook(updatedBook)
                        
                        await MainActor.run {
                            self.fullContent = content
                            self.pages = paginateText(content, limit: 1200)
                            self.isLoadingContent = false
                            self.loadingProgress = 1.0
                            print("[READER] ✅ Loaded \(content.count) characters from Gutenberg, \(pages.count) pages")
                        }
                        return
                    }
                    
                    // Fallback
                    await MainActor.run {
                        self.fullContent = book.content
                        self.pages = paginateText(book.content, limit: 1200)
                        self.isLoadingContent = false
                        self.loadingProgress = 1.0
                    }
                } catch {
                    print("[READER] Error loading book content: \(error)")
                    await MainActor.run {
                        self.fullContent = book.content
                        self.pages = paginateText(book.content, limit: 1200)
                        self.isLoadingContent = false
                        self.loadingProgress = 1.0
                    }
                }
            }
        } else {
            // Content already available
            fullContent = book.content
            pages = paginateText(book.content, limit: 1200)
        }
    }
    
    private func playCurrentPage() {
        if tts.isSpeaking {
            tts.pause()
        } else if tts.isPaused {
            tts.resume()
        } else {
            // Start reading from the beginning of current page/content
            let textToSpeak = mode == .pages && !pages.isEmpty ? pages[currentPage] : fullContent
            ttsStartPosition = 0
            tts.speak(textToSpeak)
        }
    }
    
    private func startReadingFromPosition(_ position: Int, inPage pageIndex: Int? = nil, inFullText: Bool = false) {
        // Stop current reading
        tts.stop()
        
        // Get the text to read from
        let sourceText: String
        if inFullText {
            sourceText = fullContent
        } else if let pageIndex = pageIndex, pageIndex < pages.count {
            sourceText = pages[pageIndex]
        } else {
            sourceText = mode == .pages && !pages.isEmpty ? pages[currentPage] : fullContent
        }
        
        // Extract text from position to end
        let startIndex = sourceText.index(sourceText.startIndex, offsetBy: min(position, sourceText.count))
        let textToRead = String(sourceText[startIndex...])
        
        if !textToRead.isEmpty {
            ttsStartPosition = position
            tts.speak(textToRead)
            print("[READER] 🎵 Starting TTS from position \(position) (Spotify-like)")
        }
    }
    
    private func speakSelectedText() {
        guard !selectedText.isEmpty else { return }
        ttsStartPosition = 0
        tts.speak(selectedText)
    }
    
    private func saveQuote(text: String, notes: String?) {
        guard let userId = authManager.userId else { return }
        
        Task {
            do {
                try await SupabaseService.shared.saveQuote(
                    userId: userId,
                    bookId: book.id,
                    quoteText: text,
                    pageNumber: mode == .pages ? currentPage + 1 : nil,
                    notes: notes
                )
                
                await MainActor.run {
                    selectedText = ""
                    selectedTextRange = nil
                    showingQuoteSheet = false
                }
            } catch {
                print("[READER] Error saving quote: \(error)")
            }
        }
    }
    
    private func paginateText(_ text: String, limit: Int) -> [String] {
        var result: [String] = []
        var current = ""
        let words = text.split(separator: " ")
        
        for word in words {
            if current.count + word.count + 1 > limit {
                result.append(current.trimmingCharacters(in: .whitespaces))
                current = String(word)
            } else {
                current += (current.isEmpty ? "" : " ") + word
            }
        }
        if !current.isEmpty { 
            result.append(current.trimmingCharacters(in: .whitespaces))
        }
        return result.isEmpty ? [text] : result
    }
    
    private func loadReadingProgress() {
        guard let userId = authManager.userId else { return }
        
        Task {
            do {
                let userBooks = try await SupabaseService.shared.fetchUserBooks(userId: userId)
                if let userBook = userBooks.first(where: { $0.bookId == book.id }) {
                    await MainActor.run {
                        readingProgress = userBook.readingProgress
                        if readingProgress > 0 && !pages.isEmpty {
                            currentPage = min(Int(readingProgress / 100.0 * Double(pages.count)), pages.count - 1)
                        }
                    }
                }
            } catch {
                print("[READER] Error loading progress: \(error)")
            }
        }
    }
    
    private func saveReadingProgress() {
        guard let userId = authManager.userId, !pages.isEmpty else { return }
        
        let progress = Double(currentPage + 1) / Double(pages.count) * 100.0
        
        Task {
            do {
                try await SupabaseService.shared.updateBookProgress(
                    userId: userId,
                    bookId: book.id,
                    progress: progress
                )
            } catch {
                print("[READER] Error saving progress: \(error)")
            }
        }
    }
}

// MARK: - Page View

struct PageView: View {
    let text: String
    let pageNumber: Int
    let totalPages: Int
    @Binding var selectedText: String
    @Binding var selectedRange: NSRange?
    let onTextTapped: (Int) -> Void
    
    var body: some View {
        ZStack {
            Color(.systemBackground)
            
            VStack(spacing: 0) {
                ClickableTextView(
                    text: text,
                    selectedText: $selectedText,
                    selectedRange: $selectedRange,
                    onTextTapped: onTextTapped
                )
            }
        }
    }
}

// MARK: - Clickable Text View

struct ClickableTextView: UIViewRepresentable {
    let text: String
    @Binding var selectedText: String
    @Binding var selectedRange: NSRange?
    let onTextTapped: (Int) -> Void
    
    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.font = UIFont.systemFont(ofSize: 20, weight: .regular)
        textView.textColor = .label
        textView.backgroundColor = .clear
        textView.isEditable = false
        textView.isSelectable = true
        textView.isScrollEnabled = true
        textView.textContainerInset = UIEdgeInsets(top: 24, left: 24, bottom: 24, right: 24)
        textView.textContainer.lineFragmentPadding = 0
        textView.textContainer.lineBreakMode = .byWordWrapping
        textView.delegate = context.coordinator
        
        // Add tap gesture to detect where user tapped
        let tapGesture = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        tapGesture.numberOfTapsRequired = 1
        textView.addGestureRecognizer(tapGesture)
        
        return textView
    }
    
    func updateUIView(_ uiView: UITextView, context: Context) {
        if uiView.text != text {
            uiView.text = text
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UITextViewDelegate {
        let parent: ClickableTextView
        
        init(_ parent: ClickableTextView) {
            self.parent = parent
        }
        
        func textViewDidChangeSelection(_ textView: UITextView) {
            if let selectedRange = textView.selectedTextRange {
                let selectedText = textView.text(in: selectedRange) ?? ""
                parent.selectedText = selectedText
                
                // Calculate character position
                let start = textView.offset(from: textView.beginningOfDocument, to: selectedRange.start)
                parent.selectedRange = NSRange(location: start, length: selectedText.count)
            }
        }
        
        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let textView = gesture.view as? UITextView else { return }
            
            let location = gesture.location(in: textView)
            let textPosition = textView.closestPosition(to: location)
            
            if let position = textPosition {
                let offset = textView.offset(from: textView.beginningOfDocument, to: position)
                // Start reading from tapped position
                parent.onTextTapped(offset)
            }
        }
    }
}

// MARK: - Speech Reader

final class SpeechReader: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published var isSpeaking = false
    @Published var isPaused = false
    @Published var rate: Float = 0.5 {
        didSet {
            // Rate will apply to next utterance
        }
    }
    @Published var currentPosition: Int = 0
    @Published var totalLength: Int = 0
    
    private let synth = AVSpeechSynthesizer()
    private var currentUtterance: AVSpeechUtterance?
    private var pausedPosition: Int = 0
    
    override init() {
        super.init()
        synth.delegate = self
    }
    
    func speak(_ text: String) {
        stop()
        
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = rate
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.pitchMultiplier = 1.0
        utterance.volume = 1.0
        
        // Try to use a high-quality voice
        if let voice = AVSpeechSynthesisVoice(identifier: AVSpeechSynthesisVoiceIdentifierAlex) {
            utterance.voice = voice
        }
        
        currentUtterance = utterance
        totalLength = text.count
        currentPosition = 0
        pausedPosition = 0
        
        synth.speak(utterance)
        isSpeaking = true
        isPaused = false
    }
    
    func pause() {
        if synth.isSpeaking {
            synth.pauseSpeaking(at: .immediate)
            isPaused = true
            isSpeaking = false
            pausedPosition = currentPosition
        }
    }
    
    func resume() {
        if isPaused {
            synth.continueSpeaking()
            isPaused = false
            isSpeaking = true
        }
    }
    
    func stop() {
        synth.stopSpeaking(at: .immediate)
        isSpeaking = false
        isPaused = false
        currentPosition = 0
        pausedPosition = 0
        currentUtterance = nil
    }
    
    // MARK: - AVSpeechSynthesizerDelegate
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        isSpeaking = true
        isPaused = false
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didPause utterance: AVSpeechUtterance) {
        isSpeaking = false
        isPaused = true
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didContinue utterance: AVSpeechUtterance) {
        isSpeaking = true
        isPaused = false
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        isSpeaking = false
        isPaused = false
        currentPosition = totalLength
        pausedPosition = 0
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange, utterance: AVSpeechUtterance) {
        currentPosition = characterRange.location + characterRange.length
    }
}
