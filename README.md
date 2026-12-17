# My Poetry

**My Poetry** is a native iOS poetry-writing and reading application built using **SwiftUI**. It provides writers with a creative space to capture inspiration, write and edit poems, organize their work, explore poetry, and improve their writing skills through interactive learning activities.

## Features

### Write and Edit
- Create new poems and continue working on saved drafts.
- Customize font styles, text size, alignment, line spacing, and text colour.
- Look up word meanings, rhymes, and similar words using Poet tools.
- Explore writing prompts and next-line suggestions.
- Save poems into collections and maintain different versions.

### Capture Everyday Inspiration
- Save quick thoughts as Instants.
- Capture text, photos, and voice notes.
- Convert writing into shareable poetry cards using available templates.

### Organize Your Writing
- Browse poems from the home screen and recent-work section.
- Create custom collections to organize poems.
- Revisit drafts, versions, and completed poems.
- Maintain a personal collection of saved words.

### Explore and Learn
- Browse the Explore feed and read poems.
- Access reader and profile screens.
- Customize the app with different visual themes.
- Practice poetry-related skills through quizzes, games, badges, and interactive learning activities.

## Tech Stack

| Technology | Purpose |
|---|---|
| Swift | Programming Language |
| SwiftUI | User Interface Development |
| Xcode | Development Environment |
| Codable | JSON Data Handling |
| UserDefaults | Local Preferences and Storage |
| Datamuse API | Rhymes and Similar Words |
| Dictionary API | Word Definitions |
| AVFoundation / Speech | Read-Aloud Functionality |
| iOS 17+ | Minimum Deployment Target |

## Getting Started

### Requirements

- macOS with a compatible version of Xcode.
- iOS 17.0 or later.
- An iPhone simulator or a physical iPhone.
- Apple Developer account/team for device signing, if required.

### Installation

1. Clone or download this repository.
2. Extract the downloaded project.
3. Open `MyPoetry.xcodeproj` in Xcode.
4. Select the MyPoetry app target.
5. Go to Signing & Capabilities and select your Apple Developer team. Set a unique Bundle Identifier if required.
6. Choose an iOS 17+ simulator or connect your iPhone.
7. Build and run the application using `Product → Run` or press `⌘ + R`.

## Project Structure

```text
MyPoetry/
│
├── MyPoetry.xcodeproj/
│
└── MyPoetry/
    │
    ├── App/
    │   └── App entry point and navigation
    │
    ├── Assets.xcassets/
    │   └── Images and visual assets
    │
    ├── Collections/
    │   └── Poetry collections and versions
    │
    ├── Components/
    │   └── Reusable UI components
    │
    ├── Editor/
    │   └── Poetry editor and writing tools
    │
    ├── Explore/
    │   └── Explore feed, reader and profile
    │
    ├── Home/
    │   └── Home screen and recent poems
    │
    ├── Learn/
    │   └── Learning activities, quizzes and games
    │
    ├── Model/
    │   └── Data models and app storage
    │
    ├── Resources/
    │   └── JSON data and fonts
    │
    └── Theme/
        └── Themes, typography and styling
```

## Data and Implementation Details

- Poems, drafts, collections, saved words, and related writing data are stored locally on the device.
- Bundled sample content is loaded when no saved application state is available.
- The selected visual theme is stored using UserDefaults.
- Poet word tools use the Datamuse API for rhymes and similar words.
- Word definitions are retrieved using dictionaryapi.dev.
- A built-in rhyme list provides fallback suggestions.
- AI-labelled writing suggestions currently use predefined prototype suggestions and do not make live AI service requests.
- The read-aloud functionality uses the iPhone's built-in speech synthesis.
- Removing the application from a device or simulator also removes its locally stored application data.

## Team C

| Role | Name |
|---|---|
| SPOC | Udita Rawat |
| Team Member | Ambika Bisht |
| Team Member | Bhumika Bhatt |
| Team Member | Disha Jha |

## Project Information

- **Project Name:** My Poetry
- **Platform:** iOS
- **Category:** Poetry and Creative Writing
- **Development Framework:** SwiftUI
- **Deployment Target:** iOS 17.0+

---

<p align="center">
  Made with SwiftUI for the love of poetry.
</p>
