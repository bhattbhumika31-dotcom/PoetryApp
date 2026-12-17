My Poetry
My Poetry is a native iOS poetry-writing and reading app built with SwiftUI. It gives writers a calm space to capture ideas, develop poems, organize finished work, explore poetry, and learn through short interactive activities.
Features
Write and edit
- Create poems and continue working on saved drafts.
- Format writing with font styles, text size, alignment, line spacing, and text colour.
- Look up word meanings, rhymes, and similar words with the Poet tools.
- Explore writing prompts and next-line suggestions.
- Save poems into collections and keep track of different versions.
Capture everyday inspiration
- Save quick thoughts as Instants.
- Capture text, photos, and voice notes.
- Turn writing into shareable poem cards using available templates.
Organize your writing
- Browse poems from the home screen and recent-work section.
- Group poems into custom collections.
- Revisit drafts, versions, and finished poems.
- Keep a personal collection of saved words.
Explore and learn
- Browse the Explore feed and read poems.
- Visit reader and profile screens.
- Choose from the app's visual themes.
- Practice poetry-related skills with quizzes, games, badges, and learning activities.
Tech stack
- Language: Swift
- UI: SwiftUI
- IDE: Xcode
- Minimum deployment target: iOS 17.0
- Data: Codable JSON models and local device storage
- Bundled content: JSON resources and an asset catalogue
Getting started
Requirements
- macOS with a compatible version of Xcode
- Xcode project support for the project's Swift and iOS settings
- iOS 17.0 or later (simulator or physical iPhone)
Run the app
1. Download and extract this repository/project.
2. Open MyPoetry.xcodeproj in Xcode.
3. Select the MyPoetry app target.
4. Under Signing & Capabilities, select your Apple Developer team. If needed, set a unique Bundle Identifier.
5. Choose an iOS 17+ iPhone simulator or connect a compatible iPhone.
6. Build and run using Product → Run or press ⌘R.
Project structure
MyPoetry/
├── MyPoetry.xcodeproj/
└── MyPoetry/
    ├── App/            # App entry point, root view, routing and navigation
    ├── Assets.xcassets/# Images, illustrations and other visual assets
    ├── Collections/    # Collection shelves, poem books and versions
    ├── Components/     # Reusable UI components
    ├── Editor/         # Writing editor, capture sheets and poem cards
    ├── Explore/        # Poetry feed, reader and profile screens
    ├── Home/           # Home screen and recent-poem cards
    ├── Learn/           # Learning screens, quizzes and games
    ├── Model/           # App models and data stores
    ├── Resources/       # Bundled JSON data and fonts
    └── Theme/           # Themes, typography and styling
Data and implementation notes
- Poems, drafts, collections, saved words, and related writing state are persisted locally on the device.
- The app loads bundled sample content when no saved app state is available.
- The selected theme is stored using UserDefaults.
- Poet word tools use the Datamuse API for rhymes/similar words and dictionaryapi.dev for definitions. Internet access is needed for live lookups; a small built-in rhyme list is available as a fallback.
- AI-labelled writing suggestions currently use predefined prototype suggestions; they do not make a live AI service request.
- The read-aloud feature uses the iPhone's built-in speech synthesis.
- Deleting the app from a simulator/device removes its locally stored app data. On a fresh launch, bundled sample content is loaded again.
Team C
Role	Name
SPOC	Udita Rawat
Team Member	Ambika Bisht
Team Member	Bhumika Bhatt
Team Member	Disha Jha
Notes
This project is an iOS SwiftUI application. It is not a web app and should be opened and run through Xcode.
Made with SwiftUI for the love of poetry.
