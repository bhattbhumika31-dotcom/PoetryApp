import SwiftUI

struct RootView: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var store: Store
    @Environment(\.theme) var theme

    var body: some View {
        ZStack(alignment: .bottom) {
            theme.bg.ignoresSafeArea()

            tabStack(0) { NavigationStack(path: $router.homePath) { HomeView().withRoutes() } }
            tabStack(1) { NavigationStack(path: $router.explorePath) { ExploreView().withRoutes() } }
            tabStack(2) { NavigationStack(path: $router.learnPath) { LearnHomeView().withRoutes() } }

            if !router.hideTabBar {
                GlassTabBar()
                    .padding(.horizontal, 20)
                    .padding(.bottom, 6)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            ToastOverlay()
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: router.hideTabBar)
        .fullScreenCover(item: $router.editor) { req in
            EditorView(request: req)
                .environment(\.theme, store.theme)
        }
        .sheet(item: $router.instant) { req in
            InstantCaptureSheet(request: req)
                .presentationDetents([.fraction(0.77), .large])
                .presentationCornerRadius(26)
                .presentationBackground(.white)
                .presentationDragIndicator(.hidden)
        }
        .sheet(item: Binding(get: { router.peekPoemID.map(IDBox.init) }, set: { router.peekPoemID = $0?.id })) { box in
            PeekSheet(poemID: box.id)
                .presentationDetents([.fraction(0.72), .large])
                .presentationCornerRadius(28)
                .presentationDragIndicator(.hidden)
        }
        .sheet(item: Binding(get: { router.finishPoemID.map(IDBox.init) }, set: { router.finishPoemID = $0?.id })) { box in
            FinishSheet(poemID: box.id)
                .presentationDetents([.large])
                .presentationCornerRadius(28)
        }
        .sheet(isPresented: $router.themePicker) {
            ThemePickerSheet()
                .presentationDetents([.height(560)])
                .presentationCornerRadius(32)
        }
    }

    @ViewBuilder
    private func tabStack<V: View>(_ i: Int, @ViewBuilder _ content: () -> V) -> some View {
        content()
            .opacity(router.tab == i ? 1 : 0)
            .allowsHitTesting(router.tab == i)
            .accessibilityHidden(router.tab != i)
    }
}

struct IDBox: Identifiable { let id: String }

extension View {
    func withRoutes() -> some View {
        self
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { r in
                RouteView(route: r).toolbar(.hidden, for: .navigationBar)
            }
    }
}

struct RouteView: View {
    let route: Route
    var body: some View {
        switch route {
        case .shelf: ShelfView()
        case .recents: RecentsView()
        case .book(let c): CollectionPageView(collection: c)
        case .systemCollection(let c): SystemCollectionView(collection: c)
        case .versions(let id): VersionsView(poemID: id)
        case .profile(let k): ProfileView(key: k)
        case .post(let id): PoemPostView(postID: id)
        case .reader(let id, let title): ReaderView(startID: id, fixedTitle: title)
        case .skill(let k): SkillView(skill: k)
        case .game(let g, let fromHome): GameView(game: g, fromHome: fromHome)
        }
    }
}

struct GlassTabBar: View {
    @EnvironmentObject var router: Router
    @Environment(\.theme) var theme
    @Namespace private var ns
    private let items: [(String, String, String)] = [
        ("My Poetry", "tab_poetry", "tab_poetry_on"),
        ("Explore", "tab_explore", "tab_explore"),
        ("Learn", "tab_learn", "tab_learn_on"),
    ]
    var body: some View {
        HStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { i in
                let on = router.tab == i
                Button {
                    Haptic.tap()
                    if router.tab == i { withAnimation { router.popToRoot() } }
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.72)) { router.tab = i }
                } label: {
                    VStack(spacing: 3) {
                        ZStack {
                            if i == 1 && on {
                                Image(systemName: "safari.fill").font(.system(size: 22))
                            } else {
                                Image(on ? items[i].2 : items[i].1).renderingMode(.template).resizable().scaledToFit()
                                    .frame(width: 25, height: 25)
                            }
                        }.frame(height: 26)
                        Text(items[i].0).font(.sf(10, on ? .semibold : .medium))
                    }
                    .foregroundStyle(on ? theme.tint : theme.label2)
                    .frame(maxWidth: .infinity).frame(height: 54)
                    .background {
                        if on {
                            Capsule().fill(theme.tint.opacity(0.13))
                                .overlay(Capsule().strokeBorder(theme.tint.opacity(0.14), lineWidth: 0.5))
                                .matchedGeometryEffect(id: "ind", in: ns)
                        }
                    }
                }
                .buttonStyle(PressStyle(scale: 0.96))
            }
        }
        .padding(4)
        .background(
            Capsule().fill(.ultraThinMaterial)
                .overlay(Capsule().fill(theme.card.opacity(0.75)))
        )
        .overlay(Capsule().strokeBorder(theme.tint.opacity(0.16), lineWidth: 0.5))
        .shadow(color: theme.tint.opacity(0.3), radius: 15, y: 12)
    }
}
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }
    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1
    }
}
