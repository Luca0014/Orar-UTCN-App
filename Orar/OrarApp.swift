import SwiftUI
import BackgroundTasks
import UserNotifications

let refreshTaskId = "dev.orar.utcn.refresh"

@main
struct OrarApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = Store.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
        }
        .backgroundTask(.appRefresh(refreshTaskId)) {
            // iOS ne trezeste din cand in cand (de obicei la cateva ore): verificam orarul
            // si programam urmatoarea verificare.
            scheduleAppRefresh()
            await Store.shared.refresh()
        }
    }
}

func scheduleAppRefresh() {
    let req = BGAppRefreshTaskRequest(identifier: refreshTaskId)
    req.earliestBeginDate = Date(timeIntervalSinceNow: 30 * 60)
    try? BGTaskScheduler.shared.submit(req)
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    // Arata notificarile si cand aplicatia e deschisa.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }
}

struct RootView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.scenePhase) private var phase
    @AppStorage("appearance") private var appearance = Appearance.system

    var body: some View {
        Group {
            if store.selection == nil {
                OnboardingView { sel in
                    store.selection = sel
                    Task { await Notifications.requestPermission() }
                }
            } else {
                MainTabs()
            }
        }
        .onChange(of: appearance, initial: true) { _, a in a.apply() }
        .onChange(of: phase, initial: true) { _, phase in
            switch phase {
            case .active: Task { await store.refresh() }
            case .background: scheduleAppRefresh()
            default: break
            }
        }
    }
}

struct MainTabs: View {
    @EnvironmentObject private var store: Store

    var body: some View {
        TabView {
            ScheduleView()
                .tabItem { Label("Orar", systemImage: "calendar") }
            WeekView()
                .tabItem { Label("Săptămâna", systemImage: "square.grid.3x3") }
            ChangesView()
                .tabItem { Label("Modificări", systemImage: "clock.arrow.circlepath") }
                .badge(store.unseenChanges)
            SettingsView()
                .tabItem { Label("Setări", systemImage: "gearshape") }
        }
    }
}
