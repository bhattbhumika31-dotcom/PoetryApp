# My Poetry — SwiftUI (Xcode) project

A native SwiftUI version of `My_Poetry_v54.html`: the same three tabs, screens, pictures, avatars, poems and flow.

## Open and run

1. Unzip, then double-click **MyPoetry.xcodeproj** (needs **Xcode 16 or newer**, iOS 17+ target).
2. Select the **MyPoetry** target → *Signing & Capabilities* → choose your **Team** (and change the bundle id `com.example.mypoetry` if Xcode asks).
3. Pick an iPhone simulator (iPhone 15/16) and press **⌘R**.

Every file inside the `MyPoetry/` folder is picked up automatically (Xcode 16 synchronized folder), so you never have to "Add Files".

## Where things are

| Folder | What it holds |
|---|---|
| `App/` | App entry, navigation (`Router`, `Route`), root view, floating glass tab bar |
| `Theme/` | Colours of the 4 themes (Paper, Parchment, Terracotta, Sage), fonts, haptics |
| `Model/` | `Store` (poems, drafts/versions, collections, instants, My Words — saved to disk), `ExploreStore`, `LearnStore` |
| `Components/` | Avatar, scene image, search field, sheet header, segmented control, toast, flow layout |
| `Home/` | My Poetry home: greeting, search, Instant card, Collections row, Recents cards, compose button |
| `Collections/` | Collections (See All), book view with ribbons + cover animation, Instants, My Words, Versions, Finished-poem peek, Mark as Finished |
| `Editor/` | Writing page, format bar, dock (Instant · Poet · AI), Poet word lookup, AI starting points + next-line ideas, voice "Listening…", Save to collection, Create card + Post, Instant capture (text, photos, voice notes) |
| `Explore/` | Explore feed, Picked for you, poem page, endless reader, comments, profile, edit profile, theme picker |
| `Learn/` | Learn home, badges, streak, skills, quiz games, Word Association game |
| `Resources/` | Data exported straight from the HTML (poems, drafts, posts, comments, Learn questions, card templates) |
| `Assets.xcassets` | Every picture exported from the HTML's own SVG art (scenes, avatars, Instant card, feathers, templates) + icons |

## Notes

- The pictures are rendered from the HTML's own SVG code, so they are the same images. Animated parts (falling leaves, fireflies, hourglass) are redrawn in SwiftUI.
- Poet uses the same free APIs as the HTML (Datamuse for rhymes/similar words, dictionaryapi.dev for meanings). Without internet it falls back to a small built-in rhyme list.
- AI mode uses the same canned suggestions as the HTML prototype (no real AI call).
- "Original audio" reads the poem aloud with the iPhone's voice.
- Your changes are saved on the device. To restore the sample data, delete the app from the simulator.
