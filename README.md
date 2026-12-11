# Speak For Your Shelf

Speak For Your Shelf (SFYS) is an iOS reading and book-discovery application developed as a school project. It combines a polished SwiftUI interface with Supabase-backed authentication and data services.

## Overview

SFYS gives readers one place to discover books, organize a personal library, save quotations, track reading activity, and participate in a book-focused community.

## Key Features

- Discover books and browse curated categories
- Search and import books from the Gutendex API
- Maintain a personal shelf and reading library
- Read books with page and scroll modes
- Listen to a page or the full book with text-to-speech playback
- Tap any passage to start audiobook-style reading from that exact position
- Save quotations and personal notes
- Create community posts and comments
- Manage a cart and book orders
- Sign in with Supabase authentication
- Customize profile and app settings

## Technology

- SwiftUI and UIKit integration
- SwiftData for local models
- Supabase Auth, PostgREST, and database services
- Gutendex book API
- AVFoundation text-to-speech
- Xcode project and iOS asset catalogs

## Reader Experience

The reader supports both paginated and continuous-scroll reading. It also includes text-to-speech playback with pause, resume, and playback-rate controls.

Users can tap a specific passage in the reader to begin narration from that point, similar to returning to a chosen position in an audiobook. Selected text can also be read aloud or saved as a quotation with optional notes.

## Project Structure

```text
SFYS/
├── SFYS.xcodeproj
└── SFYS/
    ├── Controllers/
    ├── Models/
    ├── Services/
    ├── Theme/
    ├── Utils/
    └── Views/
```

## Getting Started

1. Open `SFYS.xcodeproj` in Xcode.
2. Ensure the required Supabase Swift package dependencies are attached to the `SFYS` target.
3. Configure the Supabase URL and key in the project settings or the relevant service configuration.
4. Select an iOS simulator or device.
5. Build and run the `SFYS` target.

## Notes

This repository contains a school-project implementation. Supabase credentials and environment-specific configuration should be reviewed before deploying the app outside a development environment.
