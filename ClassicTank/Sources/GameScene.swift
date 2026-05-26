import Foundation
import SpriteKit

/// 游戏主场景，承载游戏主循环及交互控制 (竖屏适配版)
class GameScene: SKScene {
    
    private var gameMap: GameMap?
    private var playerTank: PlayerTankNode?
    
    // 追踪当前按下的实体键盘按键 (支持模拟器/iPad外设)
    private var activeKeys: Set<String> = []
    
    // 多点触控追踪字典: [UITouch: 场景局部坐标]
    private var activeTouches: [UITouch: CGPoint] = [:]
    
    // 当前由虚拟摇杆触发的方向
    private var currentTouchDirection: TankDirection? = nil
    
    // 游戏是否结束状态标记
    private var isGameOver: Bool = false
    
    // 场景加载完毕时的生命周期入口
    override func didMove(to view: SKView) {
        // 设置背景色为经典坦克大战纯黑色
        self.backgroundColor = .black
        
        // 1. 预载 Plist 合图资源
        TextureAtlasReader.shared.loadAtlas(plistName: "tank.plist", pngName: "tank.png")
        TextureAtlasReader.shared.loadAtlas(plistName: "blast.plist", pngName: "blast.png")
        TextureAtlasReader.shared.loadAtlas(plistName: "item.plist", pngName: "item.png")
        
        // 播放经典关卡开场音效
        let introSound = SKAction.playSoundFileNamed("levelstarting.wav", waitForCompletion: false)
        self.run(introSound)
        
        // 2. 实例化 GameMap 关卡 1 地图
        let map = GameMap(roundName: "Round1")
        self.gameMap = map
        
        // 竖屏高能等比自适应拉伸：
        // 地图默认是 416x416 正方形。我们将其宽度等比拉伸至贴合屏幕宽度 screenW，去除两侧黑边。
        let screenW = self.size.width
        let screenH = self.size.height
        let mapScale = screenW / 416.0
        map.setScale(mapScale)
        
        // 将缩放后的正方形地图靠中偏上放置，上方留 20 作为安全状态栏空间
        let mapDisplayHeight = screenW
        let mapY = screenH - mapDisplayHeight - 20.0
        map.position = CGPoint(x: 0, y: mapY)
        
        self.addChild(map)
        
        // 3. 实例化玩家坦克并放置在 map 节点上 (使其位置坐标相对于 map 局部缩放)
        let player = PlayerTankNode()
        self.playerTank = player
        
        // 玩家初始网格在 (9, 25)
        let playerStartLocalPos = map.tileToLocalPoint(col: 9, row: 25)
        player.position = playerStartLocalPos
        map.addChild(player)
        
        // 4. 实例化敌方坦克并放置在 map 层上
        let enemy = EnemyTankNode()
        
        // 敌人初始网格在 (0, 1)
        let enemyStartLocalPos = map.tileToLocalPoint(col: 0, row: 1)
        enemy.position = enemyStartLocalPos
        map.addChild(enemy)
        
        // 5. 绘制精美奢华的掌机操作区
        setupVirtualController(controlAreaHeight: mapY)
    }
    
    // MARK: - 绘制虚拟方向键与发射键
    
    private func setupVirtualController(controlAreaHeight: CGFloat) {
        let screenW = self.size.width
        let controlCenterY = controlAreaHeight / 2.0
        
        // A. 绘制左侧虚拟 D-Pad 十字方向键背景圆盘
        let dpadCenterX: CGFloat = 90.0
        let dpadBg = SKShapeNode(circleOfRadius: 65.0)
        dpadBg.fillColor = SKColor(white: 0.15, alpha: 0.5) // 深灰色半透明
        dpadBg.strokeColor = .clear
        dpadBg.position = CGPoint(x: dpadCenterX, y: controlCenterY)
        dpadBg.zPosition = 20.0
        self.addChild(dpadBg)
        
        // 绘制十字方向按钮 (Up, Down, Left, Right)
        let btnRadius: CGFloat = 20.0
        let offsetDistance: CGFloat = 38.0
        let activeGray = SKColor(white: 0.6, alpha: 0.3)
        let borderWhite = SKColor(white: 1.0, alpha: 0.4)
        
        // 1. 向上方向键
        let upBtn = SKShapeNode(circleOfRadius: btnRadius)
        upBtn.fillColor = activeGray
        upBtn.strokeColor = borderWhite
        upBtn.lineWidth = 1.5
        upBtn.position = CGPoint(x: 0, y: offsetDistance)
        upBtn.name = "btn_up"
        dpadBg.addChild(upBtn)
        
        let upLabel = SKLabelNode(text: "▲")
        upLabel.fontSize = 15
        upLabel.fontColor = .white
        upLabel.verticalAlignmentMode = .center
        upLabel.horizontalAlignmentMode = .center
        upLabel.name = "btn_up"
        upBtn.addChild(upLabel)
        
        // 2. 向下方向键
        let downBtn = SKShapeNode(circleOfRadius: btnRadius)
        downBtn.fillColor = activeGray
        downBtn.strokeColor = borderWhite
        downBtn.lineWidth = 1.5
        downBtn.position = CGPoint(x: 0, y: -offsetDistance)
        downBtn.name = "btn_down"
        dpadBg.addChild(downBtn)
        
        let downLabel = SKLabelNode(text: "▼")
        downLabel.fontSize = 15
        downLabel.fontColor = .white
        downLabel.verticalAlignmentMode = .center
        downLabel.horizontalAlignmentMode = .center
        downLabel.name = "btn_down"
        downBtn.addChild(downLabel)
        
        // 3. 向左方向键
        let leftBtn = SKShapeNode(circleOfRadius: btnRadius)
        leftBtn.fillColor = activeGray
        leftBtn.strokeColor = borderWhite
        leftBtn.lineWidth = 1.5
        leftBtn.position = CGPoint(x: -offsetDistance, y: 0)
        leftBtn.name = "btn_left"
        dpadBg.addChild(leftBtn)
        
        let leftLabel = SKLabelNode(text: "◀")
        leftLabel.fontSize = 15
        leftLabel.fontColor = .white
        leftLabel.verticalAlignmentMode = .center
        leftLabel.horizontalAlignmentMode = .center
        leftLabel.name = "btn_left"
        leftBtn.addChild(leftLabel)
        
        // 4. 向右方向键
        let rightBtn = SKShapeNode(circleOfRadius: btnRadius)
        rightBtn.fillColor = activeGray
        rightBtn.strokeColor = borderWhite
        rightBtn.lineWidth = 1.5
        rightBtn.position = CGPoint(x: offsetDistance, y: 0)
        rightBtn.name = "btn_right"
        dpadBg.addChild(rightBtn)
        
        let rightLabel = SKLabelNode(text: "▶")
        rightLabel.fontSize = 15
        rightLabel.fontColor = .white
        rightLabel.verticalAlignmentMode = .center
        rightLabel.horizontalAlignmentMode = .center
        rightLabel.name = "btn_right"
        rightBtn.addChild(rightLabel)
        
        // B. 绘制右侧虚拟 FIRE 发射红巨星按钮
        let fireCenterX = screenW - 85.0
        let fireBtn = SKShapeNode(circleOfRadius: 40.0)
        fireBtn.fillColor = SKColor(red: 0.85, green: 0.15, blue: 0.15, alpha: 0.7) // 火红色半透明
        fireBtn.strokeColor = SKColor(red: 1.0, green: 0.4, blue: 0.4, alpha: 0.5)
        fireBtn.lineWidth = 2.0
        fireBtn.position = CGPoint(x: fireCenterX, y: controlCenterY)
        fireBtn.zPosition = 20.0
        fireBtn.name = "btn_fire"
        self.addChild(fireBtn)
        
        let fireLabel = SKLabelNode(text: "FIRE")
        fireLabel.fontName = "Arial-BoldMT"
        fireLabel.fontSize = 16
        fireLabel.fontColor = .white
        fireLabel.verticalAlignmentMode = .center
        fireLabel.horizontalAlignmentMode = .center
        fireLabel.name = "btn_fire"
        fireBtn.addChild(fireLabel)
    }
    
    // MARK: - 精准的多点触控交互引擎 (完美支持双指并用移动+射击)
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            let loc = t.location(in: self)
            activeTouches[t] = loc
            
            // 如果刚触下的一瞬间正好落在 FIRE 按钮上，则立即发射一颗子弹
            let touchedNodes = self.nodes(at: loc)
            for node in touchedNodes {
                if node.name == "btn_fire" {
                    playerTank?.fire()
                    // 按钮被点中时，提供微小的视觉缩放点击触感反馈
                    if let fireNode = node as? SKShapeNode {
                        let pressAction = SKAction.scale(to: 0.85, duration: 0.05)
                        let releaseAction = SKAction.scale(to: 1.0, duration: 0.1)
                        fireNode.run(SKAction.sequence([pressAction, releaseAction]))
                    }
                }
            }
        }
        recalculateTouchDirection()
    }
    
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            activeTouches[t] = t.location(in: self)
        }
        recalculateTouchDirection()
    }
    
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            activeTouches.removeValue(forKey: t)
        }
        recalculateTouchDirection()
    }
    
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            activeTouches.removeValue(forKey: t)
        }
        recalculateTouchDirection()
    }
    
    /// 从当前屏幕上的所有活跃触摸点中，重新测算是否有手指停留在方向控制键上
    private func recalculateTouchDirection() {
        var dpadDir: TankDirection? = nil
        
        for (_, loc) in activeTouches {
            let touchedNodes = self.nodes(at: loc)
            for node in touchedNodes {
                switch node.name {
                case "btn_up":
                    dpadDir = .up
                case "btn_down":
                    dpadDir = .down
                case "btn_left":
                    dpadDir = .left
                case "btn_right":
                    dpadDir = .right
                default:
                    break
                }
            }
        }
        
        self.currentTouchDirection = dpadDir
    }
    
    // MARK: - 实体键盘输入拦截 (兼容 Mac 模拟器与外接键盘开发调试)
    
    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        for press in presses {
            if let key = press.key {
                let char = key.characters.lowercased()
                activeKeys.insert(char)
                
                if char == " " || char == "j" {
                    playerTank?.fire()
                }
            }
        }
    }
    
    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        for press in presses {
            if let key = press.key {
                let char = key.characters.lowercased()
                activeKeys.remove(char)
            }
        }
    }
    
    // MARK: - 游戏帧循环驱动 (60 FPS)
    
    override func update(_ currentTime: TimeInterval) {
        // 如果游戏已经结束，冰冻住画面，停止一切游戏推进更新
        if isGameOver {
            return
        }
        
        guard let map = gameMap else { return }
        
        // 1. 获取当前活跃方向，优先采用虚拟摇杆 D-Pad 输入，若无则使用实体键盘
        var directionToMove: TankDirection? = currentTouchDirection
        
        if directionToMove == nil {
            if activeKeys.contains("w") {
                directionToMove = .up
            } else if activeKeys.contains("s") {
                directionToMove = .down
            } else if activeKeys.contains("a") {
                directionToMove = .left
            } else if activeKeys.contains("d") {
                directionToMove = .right
            }
        }
        
        // 2. 控制玩家坦克位移
        if let player = playerTank, let dir = directionToMove {
            player.move(to: dir, on: map)
        }
        
        // 3. 驱动敌方 AI 和子弹物理行进
        let mapChildren = map.children
        for node in mapChildren {
            if let enemy = node as? EnemyTankNode {
                enemy.updateAI(on: map)
            }
            if let bullet = node as? BulletNode {
                bullet.updateMovement()
            }
        }
        
        // 4. 统一物理碰撞检测大引擎裁决 (单一事实原则 SSOT)
        map.updateCollisions()
    }
    
    // MARK: - 游戏结束触发 (司令部被毁或玩家阵亡)
    
    /// 触发 GameOver 流程，展示经典 over 大图并播放失败音效
    func triggerGameOver() {
        if isGameOver {
            return
        }
        isGameOver = true
        
        // 1. 播放经典 Game Over 失败音效 (gameover.wav)
        let gameOverAction = SKAction.playSoundFileNamed("gameover.wav", waitForCompletion: false)
        self.run(gameOverAction)
        
        // 2. 在屏幕中央弹性推出经典的 Game Over 大图 (over.png)
        let overTexture = TextureAtlasReader.shared.getTexture(atlasName: "tank", spriteName: "over") ?? SKTexture(imageNamed: "over.png")
        let overSprite = SKSpriteNode(texture: overTexture)
        overSprite.position = CGPoint(x: self.size.width / 2.0, y: self.size.height / 2.0)
        overSprite.zPosition = 100.0
        overSprite.setScale(0.0)
        self.addChild(overSprite)
        
        // 弹出弹性动画：拉大到 1.5 倍后弹性回缩至 1.2 倍
        let scaleUp = SKAction.scale(to: 1.5, duration: 0.3)
        let scaleBack = SKAction.scale(to: 1.2, duration: 0.15)
        overSprite.run(SKAction.sequence([scaleUp, scaleBack]))
        
        print("🎮 游戏宣告结束！")
    }
}
