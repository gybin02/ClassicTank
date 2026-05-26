import Foundation
import SpriteKit

/// 坦克朝向枚举
enum TankDirection {
    case up
    case down
    case left
    case right
    
    /// 纹理方向后缀 (对应 tank.plist 中的 U/D/L/R)
    var suffix: String {
        switch self {
        case .up: return "U"
        case .down: return "D"
        case .left: return "L"
        case .right: return "R"
        }
    }
}

/// 坦克类型枚举
enum TankType {
    case player
    case enemy
}

/// 坦克基类节点，封装了移动、旋转纹理和开火动作
class TankNode: SKSpriteNode {
    
    var tankType: TankType
    var currentDirection: TankDirection = .up
    var speedVal: CGFloat = 2.0 // 行走速度
    
    // 坦克材质前缀，玩家是 "player2", 敌人是 "normal"
    var atlasPrefix: String {
        return tankType == .player ? "player2" : "normal"
    }
    
    /// 构造函数
    init(type: TankType) {
        self.tankType = type
        
        // 1. 从合图中读取初始朝上的纹理 (通过统一图集唯一源头)
        let initialTextureName = (type == .player ? "player2U" : "normalD")
        let texture = TextureAtlasReader.shared.getTexture(atlasName: "tank", spriteName: initialTextureName) ?? SKTexture()
        
        let tankSize = CGSize(width: 26.0, height: 26.0)
        
        super.init(texture: texture, color: .clear, size: tankSize)
        
        self.currentDirection = (type == .player ? .up : .down)
        self.zPosition = 5.0 // 位于地图层之上
        
        // 初始同步纹理
        updateTexture()
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    /// 更新当前坦克的纹理 (单一事实原则：无条件信赖并仅通过合图读取唯一事实源获取贴图)
    func updateTexture() {
        let textureName = "\(atlasPrefix)\(currentDirection.suffix)"
        if let newTexture = TextureAtlasReader.shared.getTexture(atlasName: "tank", spriteName: textureName) {
            self.texture = newTexture
        }
    }
    
    /// 转向并移动坦克
    /// - Parameters:
    ///   - direction: 新的移动方向
    ///   - map: 挂载的地图，用于物理碰撞预判
    func move(to direction: TankDirection, on map: GameMap) {
        let isChangingDirection = (currentDirection != direction)
        currentDirection = direction
        updateTexture()
        
        // 如果是刚刚转向，本帧就不直接位移，换向更显真实质感
        if isChangingDirection {
            return
        }
        
        // 计算移动一帧后的 3 个物理碰撞检测点
        let points = getDirection3Points(direction: direction, offset: speedVal)
        
        // 判断是否允许通行
        if map.isWalk(points: points, isClear: false) {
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
    
    /// 开火：向坦克朝向发射一枚子弹
    func fire() {
        guard let scene = self.scene else { return }
        
        // 算出子弹初始发射位置（坦克包围盒正前方偏前一点）
        var bulletPos = self.position
        let halfW = self.size.width / 2.0
        let halfH = self.size.height / 2.0
        
        switch currentDirection {
        case .up:
            bulletPos.y += (halfH + 4.0)
        case .down:
            bulletPos.y -= (halfH + 4.0)
        case .left:
            bulletPos.x -= (halfW + 4.0)
        case .right:
            bulletPos.x += (halfW + 4.0)
        }
        
        // 创建子弹并将其加到坦克相同的父节点（即 layer_0 层上）
        if let parentNode = self.parent {
            let bullet = BulletNode(direction: currentDirection)
            
            // 根据坦克类型指定子弹分类名
            bullet.name = (self.tankType == .player ? "player_bullet" : "enemy_bullet")
            
            bullet.position = bulletPos
            parentNode.addChild(bullet)
            
            // 播放经典的发射音效
            let shootSound = SKAction.playSoundFileNamed("shoot.wav", waitForCompletion: false)
            self.run(shootSound)
        }
    }
    
    /// 获取坦克前方的 3 个像素检测点以进行障碍物碰撞拦截判断
    func getDirection3Points(direction: TankDirection, offset: CGFloat) -> [CGPoint] {
        let halfW = self.size.width / 2.0
        let halfH = self.size.height / 2.0
        
        let xMin = self.position.x - halfW
        let xMax = self.position.x + halfW
        let yMin = self.position.y - halfH
        let yMax = self.position.y + halfH
        
        var points: [CGPoint] = []
        
        switch direction {
        case .left:
            let targetX = xMin - offset
            let midY = yMin + halfH
            points.append(CGPoint(x: targetX, y: yMin))
            points.append(CGPoint(x: targetX, y: midY))
            points.append(CGPoint(x: targetX, y: yMax))
            
        case .right:
            let targetX = xMax + offset
            let midY = yMin + halfH
            points.append(CGPoint(x: targetX, y: yMin))
            points.append(CGPoint(x: targetX, y: midY))
            points.append(CGPoint(x: targetX, y: yMax))
            
        case .up:
            let targetY = yMax + offset
            let midX = xMin + halfW
            points.append(CGPoint(x: xMin, y: targetY))
            points.append(CGPoint(x: midX, y: targetY))
            points.append(CGPoint(x: xMax, y: targetY))
            
        case .down:
            let targetY = yMin - offset
            let midX = xMin + halfW
            points.append(CGPoint(x: xMin, y: targetY))
            points.append(CGPoint(x: midX, y: targetY))
            points.append(CGPoint(x: xMax, y: targetY))
        }
        
        return points
    }
}
