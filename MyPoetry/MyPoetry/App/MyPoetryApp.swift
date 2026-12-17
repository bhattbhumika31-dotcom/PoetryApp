import SwiftUI

@main
struct MyPoetryApp: App {
    @StateObject private var store = Store()
    @StateObject private var explore = ExploreStore()
    @StateObject private var learn = LearnStore()
    @StateObject private var router = Router()
    @StateObject private var toaster = Toaster()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(explore)
                .environmentObject(learn)
                .environmentObject(router)
                .environmentObject(toaster)
                .environment(\.theme, store.theme)
                .tint(store.theme.tint)
                .preferredColorScheme(.light)
        }
    }
}

enum Route: Hashable {
    case shelf
    case recents
    case book(String)
    case systemCollection(String)
    case versions(String)
    case profile(String)
    case post(String)
    case reader(String, String)
    case skill(String)
    case game(String, Bool)
}

struct EditorRequest: Identifiable, Equatable {
    let id = UUID()
    var poemID: String? = nil
    var instantSeedID: String? = nil
    var tool: String? = nil
    var versionID: Int? = nil
}

struct InstantRequest: Identifiable, Equatable {
    let id = UUID()
    var poemID: String? = nil   
}

@MainActor
final class Router: ObservableObject {
    @Published var tab = 0
    @Published var homePath = NavigationPath()
    @Published var explorePath = NavigationPath()
    @Published var learnPath = NavigationPath()
    @Published var editor: EditorRequest?
    @Published var instant: InstantRequest?
    @Published var peekPoemID: String?
    @Published var finishPoemID: String?
    @Published var hideTabBar = false
    @Published var themePicker = false

    func push(_ r: Route) {
        switch tab {
        case 1: explorePath.append(r)
        case 2: learnPath.append(r)
        default: homePath.append(r)
        }
    }
    func popToRoot() {
        switch tab {
        case 1: explorePath = NavigationPath()
        case 2: learnPath = NavigationPath()
        default: homePath = NavigationPath()
        }
    }
    func openEditor(poem: String? = nil, seed: String? = nil, tool: String? = nil, version: Int? = nil) {
        editor = EditorRequest(poemID: poem, instantSeedID: seed, tool: tool, versionID: version)
    }
}
