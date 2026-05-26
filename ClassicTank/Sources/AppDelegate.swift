import UIKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // 创建窗口，覆盖整个屏幕
        window = UIWindow(frame: UIScreen.main.bounds)
        
        // 实例化游戏主控制器
        let gameVC = GameViewController()
        window?.rootViewController = gameVC
        
        // 显示窗口
        window?.makeKeyAndVisible()
        return true
    }
}
