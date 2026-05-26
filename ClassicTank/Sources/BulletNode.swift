import Foundation
import SpriteKit

/// 子弹节点类，继承自 SKSpriteNode (精简数据实体版)
class BulletNode: SKSpriteNode {
    
    /// 子弹飞行朝向
    var direction: TankDirection
    
    /// 子弹每帧飞行像素步长
    var speedVal: CGFloat = 4.0
    
    init(direction: TankDirection) {
        self.direction = direction
        
        // 从 tank 合图大图中获取统一子弹纹理
        let texture = TextureAtlasReader.shared.getTexture(atlasName: "tank", spriteName: "bullet") ?? SKTexture()
        let bulletSize = CGSize(width: 6.0, height: 6.0)
        
        super.init(texture: texture, color: .clear, size: bulletSize)
        
        // zPosition 位于地图层与坦克层之上，表现飞行在上层
        self.zPosition = 6.0
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    /// 驱动子弹沿当前发射方向位移 (碰撞由物理大引擎 GameMap 统一裁决)
    func updateMovement() {
        switch direction {
        case .up:
            self.position.y += speedVal
        case .down:
            self.position.y -= speedVal
        case .left:
            self.position.x -= speedVal
        case .right:
            self.position.x += speedVal
        }
    }
}
