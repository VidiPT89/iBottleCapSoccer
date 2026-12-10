import Observation
import SwiftUI

enum Route: Hashable {
    case modes
    case setup(GameMode)
    case match(MatchLaunch)
    case collection
    case cup
    case league
    case puzzles
    case records
    case settings
}

/// A rules card waiting to be read before going on to `next`.
struct PendingRules: Identifiable {
    let id = UUID()
    let mode: GameMode
    let next: Route
}

@Observable
@MainActor
final class Navigator {
    var path: [Route] = []
    var rules: PendingRules?

    /// Goes to `next`, showing the mode's rules card first unless it was hidden.
    func go(_ next: Route, rulesFor mode: GameMode?, app: AppModel) {
        if let mode, !app.save.hiddenRules.contains(mode) {
            rules = PendingRules(mode: mode, next: next)
        } else {
            path.append(next)
        }
    }

    func home() { path.removeAll() }
}

struct RootView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var nav = Navigator()
    @State private var showIntro = true

    var body: some View {
        ZStack {
            NavigationStack(path: $nav.path) {
                HomeView()
                    .navigationDestination(for: Route.self) { route in
                        destination(route)
                    }
            }
            .environment(nav)
            .sheet(item: $nav.rules) { pending in
                RulesCardView(mode: pending.mode) {
                    nav.rules = nil
                    nav.path.append(pending.next)
                }
                .environment(app)
                .preferredColorScheme(app.settings.appearance.colorScheme)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }

            if showIntro {
                SplashView {
                    withAnimation(.easeInOut(duration: reduceMotion ? 0.3 : 0.55)) { showIntro = false }
                }
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 1.08)))
                .zIndex(1)
            }
        }
    }

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .modes:
            ModesView()
        case .setup(let mode):
            SetupView(mode: mode)
        case .match(let launch):
            MatchView(launch: launch, onExit: { exit(from: launch) }, onNextRound: nextRound(after: launch))
        case .collection:
            CollectionView()
        case .cup:
            CupView()
        case .league:
            LeagueView()
        case .puzzles:
            PuzzlesView()
        case .records:
            RecordsView()
        case .settings:
            SettingsView()
        }
    }
}

extension RootView {
    /// Leaving a match goes back to where it was started from.
    fileprivate func exit(from launch: MatchLaunch) {
        switch launch.mode {
        case .cup: nav.path = [.cup]
        case .league: nav.path = [.league]
        case .puzzles: nav.path = [.puzzles]
        default: nav.home()
        }
    }

    /// What the summary's carry-on button does: the next cup tie, league round or challenge.
    fileprivate func nextRound(after launch: MatchLaunch) -> (() -> Void)? {
        switch launch.mode {
        case .cup:
            return {
                guard let cup = app.save.cup, let rival = cup.opponent else {
                    nav.path = [.cup]
                    return
                }
                nav.path = [.cup, .match(MatchLaunch.make(mode: .cup, app: app, awayTeam: rival, level: cup.level))]
            }
        case .league:
            return {
                guard let league = app.save.league, let rival = league.opponent else {
                    nav.path = [.league]
                    return
                }
                nav.path = [.league, .match(MatchLaunch.make(mode: .league, app: app, awayTeam: rival, level: league.level))]
            }
        case .puzzles:
            return {
                let next = (launch.puzzle ?? 0) + 1
                guard next < Puzzles.count else {
                    nav.path = [.puzzles]
                    return
                }
                nav.path = [.puzzles, .match(MatchLaunch.puzzle(next, app: app))]
            }
        default:
            return nil
        }
    }
}

/// A navigation bar title in the app's rounded style, with a back button that keeps the swipe gesture.
struct ScreenTitle: ViewModifier {
    let title: String

    func body(content: Content) -> some View {
        content
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(.hidden, for: .navigationBar)
    }
}

extension View {
    func screenTitle(_ title: String) -> some View { modifier(ScreenTitle(title: title)) }
}
