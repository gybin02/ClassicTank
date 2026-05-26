import Foundation
import SpriteKit

/// 网格瓦片类型枚举，完全对应原版 Cocos TILE_ID 及大本营 GID
enum TileID: Int {
    case normal = 0
    case null1 = 1
    case null2 = 2
    case grass3 = 3
    case grass4 = 4
    case steel5 = 5
    case steel6 = 6
    case null7 = 7
    case null8 = 8
    case grass9 = 9
    case grass10 = 10
    case steel11 = 11
    case steel12 = 12
    case wall13 = 13
    case wall14 = 14
    case wall19 = 19
    case wall20 = 20
    
    // 大本营老鹰 GID
    case eagle17 = 17
    case eagle18 = 18
    case eagle23 = 23
    case eagle24 = 24
    
    /// 是否为普通可击碎的砖墙
    var isWall: Bool {
        return self == .wall13 || self == .wall14 || self == .wall19 || self == .wall20
    }
    
    /// 是否为坚固不可击碎的钢墙
    var isSteel: Bool {
        return self == .steel5 || self == .steel6 || self == .steel11 || self == .steel12
    }
    
    /// 是否为老鹰大本营司令部的瓦片
    var isEagle: Bool {
        return self == .eagle17 || self == .eagle18 || self == .eagle23 || self == .eagle24
    }
    
    /// 是否为不可通行的障碍物 (普通砖墙、坚实钢墙、大本营老鹰)
    var isObstacle: Bool {
        return isWall || isSteel || isEagle
    }
}

/// 游戏地图与统一物理碰撞检测引擎
class GameMap: SKNode {
    
    // 地图大小固定为 26x26 网格
    let mapCols = 26
    let mapRows = 26
    let tileSize: CGFloat = 16.0
    
    // 瓦片图层的数据数组 (一维数组表示 cols * rows 长度)
    private var layer0Data: [Int] = []
    private var layer1Data: [Int] = []
    
    // 运行时切割好的缓存纹理 (GID -> SKTexture)
    private var tileTextures: [Int: SKTexture] = [:]
    
    // 瓦片渲染节点缓存，键为 "col,row" 方便高速定位
    private var tileNodes: [String: SKSpriteNode] = [:]
    
    /// 构造函数：加载对应关卡名称 (如 "Round1")
    init(roundName: String) {
        super.init()
        
        // 1. 初始化瓦片纹理库 (切割 landform.png)
        setupTileTextures()
        
        // 2. 加载关卡 JSON 文件并渲染
        loadLevel(named: roundName)
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    /// 解析 landform.png 动态切割 36 个瓦片
    private func setupTileTextures() {
        let baseTexture = SKTexture(imageNamed: "landform.png")
        let cols = 6
        let rows = 6
        let w = 1.0 / CGFloat(cols)
        let h = 1.0 / CGFloat(rows)
        
        for gid in 1...36 {
            let r = (gid - 1) / cols
            let c = (gid - 1) % cols
            
            // Y 轴反转归一化切图
            let rect = CGRect(
                x: CGFloat(c) * w,
                y: CGFloat(rows - 1 - r) * h,
                width: w,
                height: h
            )
            tileTextures[gid] = SKTexture(rect: rect, in: baseTexture)
        }
    }
    
    /// 从 Resources 加载 JSON 并解析关卡
    private func loadLevel(named roundName: String) {
        guard let path = Bundle.main.path(forResource: roundName, ofType: "json"),
              let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
              let jsonDict = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] else {
            print("❌ 无法读取关卡数据: \(roundName).json")
            return
        }
        
        guard let layers = jsonDict["layers"] as? [String: [Int]] else {
            print("❌ JSON 关卡图层格式错误")
            return
        }
        
        self.layer0Data = layers["layer_0"] ?? Array(repeating: 0, count: mapCols * mapRows)
        self.layer1Data = layers["layer_1"] ?? Array(repeating: 0, count: mapCols * mapRows)
        
        renderMap()
    }
    
    /// 渲染整个地图
    private func renderMap() {
        self.removeAllChildren()
        self.tileNodes.removeAll()
        
        let mapHeight = CGFloat(mapRows) * tileSize
        
        for r in 0..<mapRows {
            for c in 0..<mapCols {
                let index = r * mapCols + c
                
                // 1. 渲染交互与阻挡层 layer_0
                let gid0 = layer0Data[index]
                if gid0 > 0, let texture = tileTextures[gid0] {
                    let tileSprite = SKSpriteNode(texture: texture, size: CGSize(width: tileSize, height: tileSize))
                    tileSprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
                    
                    let x = CGFloat(c) * tileSize + tileSize / 2.0
                    let y = mapHeight - (CGFloat(r) * tileSize + tileSize / 2.0)
                    tileSprite.position = CGPoint(x: x, y: y)
                    
                    self.addChild(tileSprite)
                    tileNodes["\(c),\(r)"] = tileSprite
                }
                
                // 2. 渲染遮挡层 layer_1
                let gid1 = layer1Data[index]
                if gid1 > 0, let texture = tileTextures[gid1] {
                    let tileSprite = SKSpriteNode(texture: texture, size: CGSize(width: tileSize, height: tileSize))
                    tileSprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
                    
                    let x = CGFloat(c) * tileSize + tileSize / 2.0
                    let y = mapHeight - (CGFloat(r) * tileSize + tileSize / 2.0)
                    tileSprite.position = CGPoint(x: x, y: y)
                    
                    tileSprite.zPosition = 10.0
                    self.addChild(tileSprite)
                }
            }
        }
    }
    
    // MARK: - 坐标系统转换
    
    func tileToLocalPoint(col: Int, row: Int) -> CGPoint {
        let x = CGFloat(col) * tileSize + tileSize / 2.0
        let y = (CGFloat(mapRows) * tileSize) - (CGFloat(row) * tileSize + tileSize / 2.0)
        return CGPoint(x: x, y: y)
    }
    
    func localPointToTile(point: CGPoint) -> (col: Int, row: Int) {
        let col = Int(floor(point.x / tileSize))
        let mapHeight = CGFloat(mapRows) * tileSize
        let row = Int(floor((mapHeight - point.y) / tileSize))
        return (col, row)
    }
    
    // MARK: - 寻路与阻挡物理检测单一事实 (SSOT)
    
    /// 判定点数组在地图上是否可以通行 (用于坦克前进预判)
    func isWalk(points: [CGPoint], isClear: Bool = false) -> Bool {
        for pt in points {
            let (col, row) = localPointToTile(point: pt)
            
            // 越界阻挡
            if col < 0 || col >= mapCols || row < 0 || row >= mapRows {
                return false
            }
            
            // 网格阻挡判定
            let index = row * mapCols + col
            let gid = layer0Data[index]
            
            if gid > 0, let tileType = TileID(rawValue: gid) {
                if tileType.isObstacle {
                    if (tileType.isWall || tileType.isEagle) && isClear {
                        clearTileAt(col: col, row: row)
                    }
                    return false
                }
            }
        }
        return true
    }
    
    /// 判断指定网格坐标是否可以安全通行 (无阻挡且不越界)
    func isTileWalkable(col: Int, row: Int) -> Bool {
        if col < 0 || col >= mapCols || row < 0 || row >= mapRows {
            return false
        }
        let index = row * mapCols + col
        let gid = layer0Data[index]
        if gid > 0, let tileType = TileID(rawValue: gid) {
            return !tileType.isObstacle
        }
        return true
    }
    
    /// 清除并击碎网格点上的物理瓦片
    private func clearTileAt(col: Int, row: Int) {
        let index = row * mapCols + col
        
        // 老鹰司令部大本营被击碎判定 (col 12-13, row 24-25)
        if (col == 12 || col == 13) && (row == 24 || row == 25) {
            if let scene = self.scene as? GameScene {
                scene.triggerGameOver()
            }
        }
        
        layer0Data[index] = TileID.null1.rawValue
        
        let key = "\(col),\(row)"
        if let node = tileNodes[key] {
            let shrink = SKAction.scale(to: 0.0, duration: 0.1)
            let remove = SKAction.removeFromParent()
            node.run(SKAction.sequence([shrink, remove]))
            tileNodes.removeValue(forKey: key)
        }
    }
    
    // MARK: - 统一物理与碰撞裁决大引擎 (SSOT 物理核心)
    
    /// 集中在每帧 update 阶段，遍历检测并裁决所有的子弹撞击环境与坦克相交碰撞
    func updateCollisions() {
        var playerBullets: [BulletNode] = []
        var enemyBullets: [BulletNode] = []
        var playerTanks: [PlayerTankNode] = []
        var enemyTanks: [EnemyTankNode] = []
        
        // 1. 大普查：遍历收集地图下的所有活动节点
        for child in self.children {
            if let bullet = child as? BulletNode {
                if bullet.name == "player_bullet" {
                    playerBullets.append(bullet)
                } else if bullet.name == "enemy_bullet" {
                    enemyBullets.append(bullet)
                }
            } else if let player = child as? PlayerTankNode {
                playerTanks.append(player)
            } else if let enemy = child as? EnemyTankNode {
                enemyTanks.append(enemy)
            }
        }
        
        // 2. 裁决子弹与坦克的交织碰撞 (intersects)
        
        // A. 玩家子弹与敌方坦克的碰撞判定
        for bullet in playerBullets {
            for enemy in enemyTanks {
                // 如果节点依旧活跃，且包围盒发生了重合相交
                if bullet.parent != nil && enemy.parent != nil && bullet.intersects(enemy) {
                    bullet.removeFromParent()
                    enemy.removeFromParent()
                    
                    // 播放敌军被消灭音效 (eexplosion.wav)
                    let sound = SKAction.playSoundFileNamed("eexplosion.wav", waitForCompletion: false)
                    self.run(sound)
                    
                    // 触发大爆炸帧动画
                    playBlastAnimation(at: enemy.position, isLarge: true)
                    break // 该子弹已销毁，跳出当前坦克遍历
                }
            }
        }
        
        // B. 敌方子弹与玩家坦克的碰撞判定
        for bullet in enemyBullets {
            for player in playerTanks {
                if bullet.parent != nil && player.parent != nil && bullet.intersects(player) {
                    bullet.removeFromParent()
                    player.removeFromParent()
                    
                    // 播放玩家惨烈大爆炸音效 (fexplosion.wav)
                    let sound = SKAction.playSoundFileNamed("fexplosion.wav", waitForCompletion: false)
                    self.run(sound)
                    
                    playBlastAnimation(at: player.position, isLarge: true)
                    
                    // 触发 GameOver
                    if let scene = self.scene as? GameScene {
                        scene.triggerGameOver()
                    }
                    break
                }
            }
        }
        
        // 3. 裁决所有子弹与地图网格环境的碰撞
        let allActiveBullets = playerBullets + enemyBullets
        for bullet in allActiveBullets {
            if bullet.parent == nil { continue }
            
            // 子弹探测前方微小偏移点
            let bulletDetectPt = getBulletDetectionPoint(bullet: bullet)
            
            // isClear 传入 true，网格如果阻挡且是墙壁，则 clearTileAt 自动碎裂
            if !self.isWalk(points: [bulletDetectPt], isClear: true) {
                bullet.removeFromParent()
                
                // 根据击碎后的状态，辨别是击中钢墙还是砖墙以播放不同音效
                let (col, row) = localPointToTile(point: bulletDetectPt)
                let isSteelHit = !self.isTileWalkable(col: col, row: row)
                
                if isSteelHit {
                    let sound = SKAction.playSoundFileNamed("steelhit.wav", waitForCompletion: false)
                    self.run(sound)
                } else {
                    let sound = SKAction.playSoundFileNamed("brickhit.wav", waitForCompletion: false)
                    self.run(sound)
                    
                    // 普通砖块击碎触发小爆炸特效
                    playBlastAnimation(at: bulletDetectPt, isLarge: false)
                }
            }
        }
    }
    
    /// 计算子弹探测点位置
    private func getBulletDetectionPoint(bullet: BulletNode) -> CGPoint {
        var detectPt = bullet.position
        let offset: CGFloat = 3.0
        switch bullet.direction {
        case .up: detectPt.y += offset
        case .down: detectPt.y -= offset
        case .left: detectPt.x -= offset
        case .right: detectPt.x += offset
        }
        return detectPt
    }
    
    /// 在指定位置播发爆炸帧动画
    private func playBlastAnimation(at position: CGPoint, isLarge: Bool) {
        if let firstFrame = TextureAtlasReader.shared.getTexture(atlasName: "blast", spriteName: "blast1") {
            let sizeVal: CGFloat = isLarge ? 28.0 : 16.0
            let blastSprite = SKSpriteNode(texture: firstFrame, size: CGSize(width: sizeVal, height: sizeVal))
            blastSprite.position = position
            blastSprite.zPosition = 8.0
            self.addChild(blastSprite)
            
            var frames: [SKTexture] = []
            for i in 1...8 {
                if let tex = TextureAtlasReader.shared.getTexture(atlasName: "blast", spriteName: "blast\(i)") {
                    frames.append(tex)
                }
            }
            
            let anim = SKAction.animate(with: frames, timePerFrame: 0.04)
            let remove = SKAction.removeFromParent()
            blastSprite.run(SKAction.sequence([anim, remove]))
        }
    }
}
