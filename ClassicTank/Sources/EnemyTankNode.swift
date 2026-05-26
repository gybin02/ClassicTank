import Foundation
import SpriteKit

/// 敌方坦克 AI 状态
enum EnemyAIState {
    case random  // 经典随机游走杂兵
    case attack  // 智能寻路自动进攻型
}

/// 敌方坦克节点类，继承自 TankNode
class EnemyTankNode: TankNode {
    
    // AI 决策和开火计数器
    private var moveTime: Int = 0
    private var bulletTime: Int = 0
    
    // 敌人的 AI 类型，在初始化时随机分配
    var aiState: EnemyAIState = .random
    
    init() {
        super.init(type: .enemy)
        
        // 敌军移动速度 (每帧像素)
        self.speedVal = 1.5
        
        // 50% 概率成为高侵略性的寻路自动进攻 AI，50% 保持经典随机游走
        self.aiState = (arc4random_uniform(100) < 50 ? .attack : .random)
        
        // 初始默认向下移动
        self.currentDirection = .down
        self.updateTexture()
        
        self.name = "enemy"
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    /// 由主场景循环 update 驱动的敌人 AI 更新函数
    /// - Parameter map: 碰撞检测和寻路所需的地图引用
    func updateAI(on map: GameMap) {
        moveTime += 1
        bulletTime += 1
        
        // 1. 每隔 10 帧做一次移动及方向决策
        if moveTime % 10 == 0 {
            executeAIMove(on: map)
        }
        
        // 2. 每隔 30 帧做一次自动射击判定
        if bulletTime % 30 == 0 {
            self.fire()
        }
    }
    
    /// 执行 AI 移动决策
    private func executeAIMove(on map: GameMap) {
        // 尝试从父节点 (map 节点) 寻找玩家坦克
        if let playerNode = self.parent?.childNode(withName: "player") as? PlayerTankNode, aiState == .attack {
            // 获取敌人和玩家的网格坐标
            let enemyTile = map.localPointToTile(point: self.position)
            let playerTile = map.localPointToTile(point: playerNode.position)
            
            // 采用 BFS 寻找直达玩家的最短路径
            if let path = findPath(from: enemyTile, to: playerTile, on: map), !path.isEmpty {
                // 取出路径第一步的方向并移动
                let nextDirection = path.first!
                self.move(to: nextDirection, on: map)
                return
            }
        }
        
        // 默认退化行为：经典随机游走
        executeRandomMove(on: map)
    }
    
    /// 经典的随机游走机制
    private func executeRandomMove(on map: GameMap) {
        let points = getDirection3Points(direction: currentDirection, offset: speedVal)
        
        if map.isWalk(points: points, isClear: false) {
            // 畅通无阻：如果是第 100 帧 (10 次 AI 行动) 累积，则小概率换个方向
            if moveTime % 100 == 0 {
                updateDirection()
            } else {
                self.move(to: currentDirection, on: map)
            }
        } else {
            // 碰壁：立即随机换向
            updateDirection()
        }
    }
    
    /// 随机选择一个新朝向
    private func updateDirection() {
        let allDirections: [TankDirection] = [.left, .right, .up, .down]
        let randomIndex = Int(arc4random_uniform(UInt32(allDirections.count)))
        self.currentDirection = allDirections[randomIndex]
        self.updateTexture()
    }
    
    // MARK: - 寻路搜索算法 (基于最短路径广度优先 BFS 算法)
    
    /// 寻找网格之间的避障最短路径方向
    private func findPath(
        from start: (col: Int, row: Int),
        to target: (col: Int, row: Int),
        on map: GameMap
    ) -> [TankDirection]? {
        // 起终点重合直接返回空
        if start.col == target.col && start.row == target.row {
            return []
        }
        
        // 存储队列：(当前col, 当前row, 已走过的方向路线)
        var queue: [(col: Int, row: Int, path: [TankDirection])] = [(start.col, start.row, [])]
        
        // 已探索的格标记集
        var visited = Set<String>()
        visited.insert("\(start.col),\(start.row)")
        
        // 四个基础移动向量 (上, 下, 左, 右)
        // 注：地图坐标系中，row 减少代表向上走，row 增加代表向下走
        let moves: [(dir: TankDirection, dc: Int, dr: Int)] = [
            (.up, 0, -1),
            (.down, 0, 1),
            (.left, -1, 0),
            (.right, 1, 0)
        ]
        
        while !queue.isEmpty {
            let current = queue.removeFirst()
            
            // 成功追踪到目标网格
            if current.col == target.col && current.row == target.row {
                return current.path
            }
            
            for m in moves {
                let nextCol = current.col + m.dc
                let nextRow = current.row + m.dr
                
                // 1. 地图边界剪枝
                if nextCol < 0 || nextCol >= map.mapCols || nextRow < 0 || nextRow >= map.mapRows {
                    continue
                }
                
                // 2. 避免回路重复检索
                let key = "\(nextCol),\(nextRow)"
                if visited.contains(key) {
                    continue
                }
                
                // 3. 障碍物碰撞检测判定
                if map.isTileWalkable(col: nextCol, row: nextRow) {
                    visited.insert(key)
                    queue.append((nextCol, nextRow, current.path + [m.dir]))
                }
            }
        }
        
        return nil // 无通路
    }
}
