import SwiftUI
import Firebase


class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        FirebaseApp.configure()
        return true
    }
}


@main
struct MouseTradeApp: App {
    
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject var landManager = LandManager()
    
    var body: some Scene {
        WindowGroup {
//            ContentView()
            SplashView()
                .preferredColorScheme(.dark)
                .environmentObject(landManager)
        }
    }
}
