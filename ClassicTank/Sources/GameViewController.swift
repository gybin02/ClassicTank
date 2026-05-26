import UIKit
import SpriteKit

class GameViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        
        // 强行把当前 View 转为 SKView
        let skView = SKView(frame: self.view.bounds)
        self.view = skView
        
        // 性能调试配置 (可根据需要关闭)
        skView.showsFPS = true
        skView.showsNodeCount = true
        
        // 开启多点触控支持
        skView.isMultipleTouchEnabled = true
        
        // 初始化并呈现游戏场景 (宽高以 416x416 像素为基准，这是 26x26 瓦片，每个 16 像素的标准坦克大战屏幕)
        // 不过由于我们会在场景里进行居中自适应缩放，我们直接按屏幕大小来初始化场景
        let scene = GameScene(size: CGSize(width: skView.bounds.width, height: skView.bounds.height))
        scene.scaleMode = .aspectFill
        
        // 呈现场景
        skView.presentScene(scene)
    }

    // 只支持竖屏
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .portrait
    }

    // 隐藏状态栏
    override var prefersStatusBarHidden: Bool {
        return true
    }
}
