import UIKit
import UserNotifications
import WidgetKit


@main final class Application: UIResponder, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ app: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        Police.enregistrer()
        UNUserNotificationCenter.current().delegate = self
        Task { await Avis.reprendre() }
        return true
    }
    func application(_ app: UIApplication, configurationForConnecting s: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let c = UISceneConfiguration(name: "Principale", sessionRole: s.role)
        c.delegateClass = Scene.self
        return c
    }
    func application(_ app: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken jeton: Data) {
        Avis.recu(jeton.map { String(format: "%02x", $0) }.joined())
    }
    func application(_ app: UIApplication, didFailToRegisterForRemoteNotificationsWithError e: Error) { Avis.recu(nil) }

    @objc(userNotificationCenter:willPresentNotification:withCompletionHandler:)
    func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent n: UNNotification, withCompletionHandler fin: @escaping (UNNotificationPresentationOptions) -> Void) { fin([.banner, .list, .sound]) }
    @objc(userNotificationCenter:didReceiveNotificationResponse:withCompletionHandler:)
    func userNotificationCenter(_ c: UNUserNotificationCenter, didReceive r: UNNotificationResponse, withCompletionHandler fin: @escaping () -> Void) {
        Coquille.ouvrir(r.notification.request.content.userInfo["lien"] as? String ?? "")
        fin()
    }
}

final class Scene: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    func scene(_ scene: UIScene, willConnectTo s: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let s = scene as? UIWindowScene else { return }
        let f = UIWindow(windowScene: s)
        f.rootViewController = Coquille()
        window = f
        f.makeKeyAndVisible()
    }
    func sceneDidBecomeActive(_ scene: UIScene) { WidgetCenter.shared.reloadAllTimelines() }
}
