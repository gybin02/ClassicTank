# 经典坦克大战 iOS SpriteKit 重写版

本项目是将原 Cocos Creator 2.x 经典坦克小游戏，使用原生的 iOS **SpriteKit** 游戏引擎进行重写的完整 Swift 版本。项目利用 **XcodeGen** 进行自动化 Xcode 工程配置和生命周期管理，以确保极简、无冗余、纯原生的工程架构。

---

## 🛠️ 核心架构设计

iOS 版在保留 Cocos 原作的核心手感、AI 机制与地图障碍完全一致的基础上，针对原生 iOS 开发进行了多项高度优雅的设计优化：

1. **合图资源 Plist 动态解析 (无损复用)**
   - 对于 `tank.plist`/`tank.png`, `blast.plist`/`blast.png`, `item.plist`/`item.png` 合图大图，**完全保留原始文件**，无需物理切割。
   - 编写了 `TextureAtlasReader.swift`，利用 Swift 的 `PropertyListSerialization` 在运行时解析 Plist 配置，计算子精灵的归一化坐标并处理 Y 轴镜像反转，使用原生的 `SKTexture(rect:in:)` 动态切割生成高精度缓存纹理。
   - 地图图集 `landform.png` 同样在运行时通过 6x6 矩阵归一化切割，获取 36 个瓦片纹理。

2. **多终端屏幕自适应与居中**
   - 坦克大战标准视口大小为 26x26 网格，每个瓦片大小为 16 像素，总尺寸为 416x416 像素。
   - 在 `GameScene.swift` 中，通过精确的视口宽高偏移计算，将地图节点 `GameMap` 完美居中挂载，自动兼容 iPhone / iPad 的全屏 Landscape 横屏展现，四周保留经典的纯黑背景。

3. **双轴坐标系与越界碰撞检测对齐**
   - 统一使用 `GameMap` 作为局部物理容器。网格原点采用 Cocos/Tiled 的**左上角原点，Y轴向下**标准。通过数学公式将其映射为 SpriteKit 内部的**左下角原点，Y轴向上**的世界坐标系。
   - 完美复刻了坦克的 **“朝向前边缘三像素点判定算法”**：坦克在移动或子弹飞行前，计算其外包围盒边缘前方的 3 个点，向地图网格发起通透碰撞判定，从而在毫厘间完美还原了原作的拐弯和遇障阻挡感。

4. **实体键盘与触摸双重控制**
   - **实体键盘**：在 iPad 外接键盘或 Mac 模拟器下，原生重写 `UIResponder` 的 pressesBegan/pressesEnded 逻辑。支持使用 `W/A/S/D`（或 `w/a/s/d`）控制玩家方向与走停，按 `Space（空格）` 或 `J` 键发射子弹。
   - **屏幕触摸**：在没有实体键盘的真机上，在屏幕左半边触摸滑动直接驱使坦克改变朝向并移动，在屏幕右半边点击直接开火。

5. **编译期资源完全扁平化部署**
   - 资源文件以扁平化形式全部直接存放于 `ClassicTank/Sources` 目录下。Xcode 编译时，得益于 Group 静态拷贝机制，所有图片、Plist 字典、关卡 JSON 地图、音效文件等在打包后均直接处于 App Bundle 的根目录下（`.app/`），不存在任何子目录嵌套，满足强扁平化资源载入规则。

---

## 📂 关键类职责说明

- **[AppDelegate.swift](file:///Users/yd-sz-dn0588/Downloads/经典坦克creator/ClassicTank/Sources/AppDelegate.swift)**: 规范的 App 级生命周期入口，加载 `GameViewController` 作为 `rootViewController`。
- **[GameViewController.swift](file:///Users/yd-sz-dn0588/Downloads/经典坦克creator/ClassicTank/Sources/GameViewController.swift)**: 承载 `SKView` 的控制器，配置 FPS 及 Node 计数调试工具，只支持横屏。
- **[TextureAtlasReader.swift](file:///Users/yd-sz-dn0588/Downloads/经典坦克creator/ClassicTank/Sources/TextureAtlasReader.swift)**: 游戏核心 Plist 解析器，利用 Y 轴反转归一化算法动态裁剪大纹理并提供高效缓存。
- **[GameMap.swift](file:///Users/yd-sz-dn0588/Downloads/经典坦克creator/ClassicTank/Sources/GameMap.swift)**: 解析 `Round*.json` 网格地图，利用 `landform.png` 切片渲染瓦片，包含 `isWalk(points:isClear:)` 碰撞判定与击碎砖墙网格擦除更新接口。
- **[TankNode.swift](file:///Users/yd-sz-dn0588/Downloads/经典坦克creator/ClassicTank/Sources/TankNode.swift)**: 坦克通用基类，处理朝向、材质图集更新、发射子弹，以及前行边缘 3 点探测。
- **[PlayerTankNode.swift](file:///Users/yd-sz-dn0588/Downloads/经典坦克creator/ClassicTank/Sources/PlayerTankNode.swift)**: 继承自 `TankNode`，将类型指定为 `.player` 并指定初始位置为 `(9, 25)`。
- **[EnemyTankNode.swift](file:///Users/yd-sz-dn0588/Downloads/经典坦克creator/ClassicTank/Sources/EnemyTankNode.swift)**: 继承自 `TankNode`，提供 AI 状态更新：每 10 帧做一次行进决策（遇障或定时随机换向），每 30 帧自动开火。
- **[BulletNode.swift](file:///Users/yd-sz-dn0588/Downloads/经典坦克creator/ClassicTank/Sources/BulletNode.swift)**: 承载子弹直线飞行逻辑，实时碰撞检测。如果撞击普通砖块则清除网格并产生爆破粒子特效，自动根据材质播放 `brickhit.wav` 砖墙敲击或 `steelhit.wav` 敲击钢体音效。
- **[GameScene.swift](file:///Users/yd-sz-dn0588/Downloads/经典坦克creator/ClassicTank/Sources/GameScene.swift)**: 游戏核心控制器，整合地图与坦克，监听键盘与触摸控制，驱动 60FPS 帧循环更新。

---

## 🚀 构建与部署指南

请确保您的 Mac 系统已安装了 **XcodeGen**（用于生成 xcodeproj 文件）和 **Xcode 命令行工具**。

### 1. 资源转换与更新 (已在开发流程中完成)
若地图资源有更新，可重新在项目根目录下运行 Python 解析脚本：
```bash
python3 ClassicTank/convert_resources.py
```

### 2. 使用 XcodeGen 生成 Xcode 项目
在根目录下运行以下命令生成项目：
```bash
xcodegen generate
```
此命令将根据 `project.yml` 自动化创建出纯净的 `ClassicTank.xcodeproj`。

### 3. 使用命令行对项目进行清洁编译
运行以下命令在 iOS 模拟器架构下快速构建项目并做完整编译验证：
```bash
xcodebuild -project ClassicTank.xcodeproj -scheme ClassicTank -configuration Debug -sdk iphonesimulator -derivedDataPath Build clean build
```

### 4. 验证资源打包的扁平化存放
编译成功后，可运行以下命令验证地图、图片和音效资源是否已完全扁平化存放在 `.app` 根目录下（不含有嵌套子文件夹）：
```bash
# 验证地图 JSON 文件
find Build -name "Round1.json"
# 预期输出: Build/Build/Products/Debug-iphonesimulator/ClassicTank.app/Round1.json

# 验证精灵合图 PNG
find Build -name "tank.png"
# 预期输出: Build/Build/Products/Debug-iphonesimulator/ClassicTank.app/tank.png
```
