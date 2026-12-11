# SFYS (Speak for Your Shelf) - Project Summary

## Overview

SFYS is a comprehensive iOS book reading and community app built with SwiftUI and Supabase. It allows users to:
- Discover and read books from Project Gutenberg (77,000+ free books)
- Build a personal digital library
- Save and organize quotes from books
- Share thoughts and engage with a community
- Shop for books (free and paid)

## Architecture

### Tech Stack
- **Frontend**: SwiftUI (iOS)
- **Backend**: Supabase (PostgreSQL, Auth, Storage)
- **External APIs**: Project Gutenberg (via Gutendex API)
- **Local Storage**: SwiftData (for offline support)

### Project Structure

```
SFYS/
├── SFYS/
│   ├── SFYSApp.swift          # Main app entry point
│   ├── ContentView.swift      # Root view
│   │
│   ├── Models/                # Data models
│   │   ├── Book.swift         # Local book model (SwiftData)
│   │   ├── Quote.swift        # Quote model (SwiftData)
│   │   ├── SupabaseModels.swift  # Supabase data models
│   │   └── CommunityModels.swift # Community post models
│   │
│   ├── Services/              # Business logic & API
│   │   ├── SupabaseClient.swift    # Supabase service layer
│   │   ├── AuthManager.swift       # Authentication manager
│   │   ├── DataService.swift       # Unified data service (Supabase + Mock)
│   │   └── BookAPIService.swift    # Project Gutenberg API
│   │
│   ├── Controllers/           # ViewModels
│   │   ├── LibraryViewModel.swift
│   │   ├── NotebookViewModel.swift
│   │   └── CommunityViewModel.swift
│   │
│   ├── Views/                 # SwiftUI views
│   │   ├── MainTabView.swift      # Tab navigation
│   │   ├── AuthView.swift         # Login/Signup
│   │   ├── DiscoverView.swift     # Book discovery & search
│   │   ├── ShelfView.swift        # Personal library
│   │   ├── NotebookView.swift     # Saved quotes
│   │   ├── CommunityView.swift    # Community feed
│   │   ├── ProfileView.swift      # User profile
│   │   ├── ReaderView.swift       # Book reader with TTS
│   │   ├── CartView.swift         # Shopping cart
│   │   └── Components/            # Reusable components
│   │
│   ├── Utils/                 # Utilities
│   │   ├── Extensions.swift       # Swift extensions
│   │   ├── MockDataService.swift  # Fallback mock data
│   │   └── TextSummarizer.swift   # Text processing
│   │
│   └── Theme/                 # App theming
│       └── AppTheme.swift
│
└── Documentation/
    ├── ADD_FILES_TO_XCODE.md  # Xcode setup instructions
    ├── SUPABASE_SETUP.md      # Supabase configuration guide
    └── PROJECT_SUMMARY.md      # This file
```

## Key Features

### 1. Book Discovery
- Search 77,000+ free books from Project Gutenberg
- Browse by category (Philosophy, Fiction, Romance, etc.)
- Featured books carousel
- Import books to personal library
- Book details with synopsis and metadata

### 2. Personal Library (Shelf)
- View all owned books
- Filter by favorites, finished, or all
- Track reading progress
- Mark books as favorite or finished
- Search within library

### 3. Reading Experience
- Two reading modes: Pages and Scroll
- Text-to-speech (TTS) with speed control
- Select text to save quotes
- Reading progress tracking
- Auto-save position

### 4. Notebook (Quotes)
- Save quotes from books
- Add personal notes
- Search saved quotes
- Organize by book

### 5. Community
- Share thoughts about books
- Like and comment on posts
- View community feed
- Report inappropriate content
- Delete own posts

### 6. Shopping Cart
- Add books to cart
- Multiple payment methods
- Checkout process
- Auto-add to library after purchase

### 7. User Profile
- View reading statistics
- See recent activity
- Edit profile information
- View saved quotes and books

## Data Flow

### Authentication Flow
1. User signs up/signs in via `AuthView`
2. `AuthManager` handles authentication with Supabase
3. User profile is loaded from `profiles` table
4. App state updates to show authenticated content

### Book Discovery Flow
1. User searches or browses in `DiscoverView`
2. `BookAPIService` queries Gutendex API
3. Results displayed as `SupabaseBook` models
4. User can import books to Supabase database
5. Imported books available in `ShelfView`

### Library Management Flow
1. Books added to library via `user_books` table
2. `ShelfView` loads user's books from Supabase
3. Reading progress tracked in `user_books.reading_progress`
4. Favorites and finished status synced to database

### Community Flow
1. Posts created via `NewPostView`
2. Stored in `community_posts` table
3. `CommunityView` loads posts via RPC functions
4. Likes and comments stored in separate tables
5. Real-time updates (can be added with Supabase Realtime)

## Error Handling & Fallbacks

The app includes robust error handling:

1. **Supabase Connection**: Automatically falls back to mock data if Supabase is unavailable
2. **API Failures**: Graceful degradation with error messages
3. **Network Issues**: Retry logic and offline support
4. **Data Validation**: Input validation on all forms
5. **Logging**: Comprehensive logging with prefixes:
   - `[SUPABASE]` - Supabase operations
   - `[DATA_SERVICE]` - Data service operations
   - `[COMMUNITY]` - Community operations
   - `[DISCOVER]` - Discovery/search operations
   - `[NOTEBOOK]` - Quote operations
   - `[CART]` - Shopping cart operations

## Configuration

### Required Setup

1. **Supabase Configuration** (See `SUPABASE_SETUP.md`)
   - Set `SUPABASE_URL` environment variable or Info.plist
   - Set `SUPABASE_ANON_KEY` environment variable or Info.plist

2. **Xcode Project**
   - Add Supabase Swift SDK via Swift Package Manager
   - Ensure all files are added to target
   - Configure signing & capabilities

3. **Database Schema**
   - Create required tables in Supabase
   - Set up RLS policies
   - Create RPC functions

### Optional Configuration

- **Push Notifications**: Can be added for community updates
- **Analytics**: Can integrate Firebase Analytics or similar
- **Crash Reporting**: Can add Sentry or similar
- **Image CDN**: Can configure Supabase Storage for book covers

## Known Issues & Future Improvements

### Current Limitations
- TTS only supports English
- No offline book reading (content not cached locally)
- No real-time community updates
- Limited image caching

### Future Enhancements
- [ ] Offline reading support
- [ ] Real-time community updates
- [ ] Push notifications
- [ ] Social features (follow users, private messages)
- [ ] Reading challenges and achievements
- [ ] Book recommendations based on reading history
- [ ] EPUB/PDF file import
- [ ] Dark mode optimizations
- [ ] iPad support
- [ ] Widgets for reading stats

## Testing

### Manual Testing Checklist
- [ ] Sign up / Sign in
- [ ] Search for books
- [ ] Import book to library
- [ ] Read book with TTS
- [ ] Save quote
- [ ] Create community post
- [ ] Like and comment
- [ ] Add to cart and checkout
- [ ] View profile
- [ ] Edit profile

### Test Accounts
Create test accounts in Supabase for:
- Regular user
- Admin user (if admin features added)

## Deployment

### App Store Preparation
1. Update app version and build number
2. Configure App Store Connect
3. Prepare screenshots
4. Write app description
5. Set up TestFlight beta testing
6. Submit for review

### Environment Variables
- Development: Use Xcode scheme environment variables
- Production: Use Info.plist or secure key management
- **Never commit keys to version control!**

## Support & Documentation

- **Supabase Docs**: https://supabase.com/docs
- **SwiftUI Docs**: https://developer.apple.com/documentation/swiftui
- **Project Gutenberg**: https://www.gutenberg.org
- **Gutendex API**: https://gutendex.com

## License

[Add your license here]

## Contributors

[Add contributors here]

---

**Last Updated**: 2025
**Version**: 1.0.0

