import Foundation
import SpriteKit

/// 玩家控制的坦克节点类，继承自 TankNode 基类
class PlayerTankNode: TankNode {
    
    init() {
        // 初始化为 PLAYER 类型
        super.init(type: .player)
        
        // 可配置玩家移动速度 (每帧移动的像素数)
        self.speedVal = 2.0
        
        // 玩家名称，方便在碰撞时识别
        self.name = "player"
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
