import Foundation
import SpriteKit

/// Plist 纹理图集解析与加载类
class TextureAtlasReader {
    /// 单例实例
    static let shared = TextureAtlasReader()
    
    /// 缓存图集字典: atlasName -> [spriteName: SKTexture]
    private var caches: [String: [String: SKTexture]] = [:]
    
    private init() {}
    
    /// 加载并解析一个合图 (支持 plist 和 png 格式)
    /// - Parameters:
    ///   - plistName: 属性列表文件名 (例如 "tank.plist")
    ///   - pngName: 对应的合图大图文件名 (例如 "tank.png")
    func loadAtlas(plistName: String, pngName: String) {
        let atlasKey = plistName.replacingOccurrences(of: ".plist", with: "")
        
        // 如果已经加载缓存过，则直接返回
        if caches[atlasKey] != nil {
            return
        }
        
        // 查找 plist 文件在 bundle 根目录的路径 (因为资源是以扁平化 file 引入)
        guard let path = Bundle.main.path(forResource: atlasKey, ofType: "plist"),
              let plistData = NSDictionary(contentsOfFile: path) as? [String: Any] else {
            print("❌ 无法加载 plist 资源文件: \(plistName)")
            return
        }
        
        // 提取 frames 节点
        guard let frames = plistData["frames"] as? [String: [String: Any]] else {
            print("❌ Plist 结构解析失败，未找到 'frames' 字典: \(plistName)")
            return
        }
        
        // 加载大图纹理
        let pngBaseName = pngName.replacingOccurrences(of: ".png", with: "")
        let baseTexture = SKTexture(imageNamed: pngBaseName)
        let textureSize = baseTexture.size()
        
        var atlasTextures: [String: SKTexture] = [:]
        
        for (spriteName, frameInfo) in frames {
            guard let frameStr = frameInfo["frame"] as? String else { continue }
            
            // 解析 {{x, y}, {w, h}} 字符串
            let pixelRect = parseCGRect(from: frameStr)
            
            // 关键：Plist 坐标系 (左上角为原点, Y轴向下) 与 SpriteKit 坐标系 (左下角为原点, Y轴向上) 的转换
            // 计算归一化浮点数坐标 (0.0 -> 1.0)
            let normX = pixelRect.origin.x / textureSize.width
            let normY = (textureSize.height - pixelRect.origin.y - pixelRect.size.height) / textureSize.height
            let normW = pixelRect.size.width / textureSize.width
            let normH = pixelRect.size.height / textureSize.height
            
            let normalizedRect = CGRect(x: normX, y: normY, width: normW, height: normH)
            
            // 运行时通过 SKTexture(rect:in:) 切割子纹理
            let subTexture = SKTexture(rect: normalizedRect, in: baseTexture)
            
            // 兼容是否有 .png 后缀的查询名
            let cleanName = spriteName.replacingOccurrences(of: ".png", with: "")
            atlasTextures[cleanName] = subTexture
            atlasTextures[spriteName] = subTexture
        }
        
        caches[atlasKey] = atlasTextures
        print("✅ 成功加载图集 \(plistName)，内含精灵纹理数: \(atlasTextures.count / 2)")
    }
    
    /// 从指定图集中获取对应名称的子纹理
    /// - Parameters:
    ///   - atlasName: 图集名 (例如 "tank")
    ///   - spriteName: 精灵名 (例如 "player2U" 或 "player2U.png")
    /// - Returns: SKTexture 纹理，若不存在则返回 nil
    func getTexture(atlasName: String, spriteName: String) -> SKTexture? {
        let cleanAtlas = atlasName.replacingOccurrences(of: ".plist", with: "")
        let cleanSprite = spriteName.replacingOccurrences(of: ".png", with: "")
        
        if let atlas = caches[cleanAtlas] {
            if let texture = atlas[cleanSprite] {
                return texture
            }
        }
        print("⚠️ 未能在图集 \(cleanAtlas) 中找到纹理: \(cleanSprite)")
        return nil
    }
    
    /// 从格式为 "{{x,y},{w,h}}" 的字符串中解析出 CGRect
    private func parseCGRect(from string: String) -> CGRect {
        let cleaned = string.replacingOccurrences(of: "{", with: "").replacingOccurrences(of: "}", with: "")
        let parts = cleaned.split(separator: ",")
        
        if parts.count == 4 {
            let x = CGFloat(Double(parts[0].trimmingCharacters(in: .whitespaces)) ?? 0.0)
            let y = CGFloat(Double(parts[1].trimmingCharacters(in: .whitespaces)) ?? 0.0)
            let w = CGFloat(Double(parts[2].trimmingCharacters(in: .whitespaces)) ?? 0.0)
            let h = CGFloat(Double(parts[3].trimmingCharacters(in: .whitespaces)) ?? 0.0)
            return CGRect(x: x, y: y, width: w, height: h)
        }
        return .zero
    }
}
