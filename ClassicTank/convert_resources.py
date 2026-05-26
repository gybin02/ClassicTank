import os
import xml.etree.ElementTree as ET
import base64
import gzip
import struct
import json
import shutil

# 定义源目录和目标目录 (恢复正规的 iOS 最佳实践：代码和资源彻底分离)
COCOS_ASSETS_DIR = "/Users/yd-sz-dn0588/Downloads/经典坦克creator/assets"
IOS_RESOURCES_DIR = "/Users/yd-sz-dn0588/Downloads/经典坦克creator/ClassicTank/Resources"

def setup_directories():
    """清理并创建专属的 Resources 资源目录"""
    if os.path.exists(IOS_RESOURCES_DIR):
        shutil.rmtree(IOS_RESOURCES_DIR)
    os.makedirs(IOS_RESOURCES_DIR)
    print(f"创建专用 Resources 资源文件夹: {IOS_RESOURCES_DIR}")

def convert_tmx_to_json(tmx_path, json_path):
    """解析 TMX 压缩地图并转换为 JSON"""
    try:
        tree = ET.parse(tmx_path)
        root = tree.getroot()
        
        # 读取地图属性
        width = int(root.attrib.get("width", 26))
        height = int(root.attrib.get("height", 26))
        tilewidth = int(root.attrib.get("tilewidth", 16))
        tileheight = int(root.attrib.get("tileheight", 16))
        
        layers_data = {}
        
        # 查找所有的层
        for layer in root.findall("layer"):
            layer_name = layer.attrib.get("name")
            data_node = layer.find("data")
            
            if data_node is not None:
                encoding = data_node.attrib.get("encoding")
                compression = data_node.attrib.get("compression")
                
                raw_text = data_node.text.strip()
                decoded_bytes = base64.b64decode(raw_text)
                
                # gzip 解压
                if compression == "gzip":
                    decompressed_bytes = gzip.decompress(decoded_bytes)
                else:
                    decompressed_bytes = decoded_bytes
                
                # GID 转为 Int
                gids = []
                for i in range(0, len(decompressed_bytes), 4):
                    gid = struct.unpack("<I", decompressed_bytes[i:i+4])[0]
                    gids.append(gid)
                
                layers_data[layer_name] = gids
                
        output = {
            "width": width,
            "height": height,
            "tilewidth": tilewidth,
            "tileheight": tileheight,
            "layers": layers_data
        }
        
        with open(json_path, "w", encoding="utf-8") as f:
            json.dump(output, f, indent=4)
        
    except Exception as e:
        print(f"❌ 转换地图 {tmx_path} 失败: {e}")

def copy_general_assets():
    """拷贝通用的图片、音效、以及合图 plist 到 Resources 目录中"""
    # 1. 拷贝 landform.png
    landform_src = os.path.join(COCOS_ASSETS_DIR, "resources/tilemap/landform.png")
    if os.path.exists(landform_src):
        shutil.copy(landform_src, os.path.join(IOS_RESOURCES_DIR, "landform.png"))
        
    # 2. 拷贝大图 plist + png，以及通用图片
    img_dir = os.path.join(COCOS_ASSETS_DIR, "img")
    if os.path.exists(img_dir):
        files_to_copy = [
            "tank.png", "tank.plist",
            "blast.png", "blast.plist",
            "item.png", "item.plist",
            "ScenceStart.png", "over.png",
            "btn_back_normal.png", "btn_back_press.png",
            "playgameClose.png", "playgameNormal.png",
            "Black.png"
        ]
        for f_name in files_to_copy:
            src = os.path.join(img_dir, f_name)
            if os.path.exists(src):
                shutil.copy(src, os.path.join(IOS_RESOURCES_DIR, f_name))
                
    # 3. 拷贝音效资源
    sound_dir = os.path.join(COCOS_ASSETS_DIR, "sounds")
    if os.path.exists(sound_dir):
        for f_name in os.listdir(sound_dir):
            if f_name.endswith(".mp3") or f_name.endswith(".wav"):
                src = os.path.join(sound_dir, f_name)
                shutil.copy(src, os.path.join(IOS_RESOURCES_DIR, f_name))

def generate_project_yaml(resource_files):
    """核心优化：动态扫描并写出 project.yml，将每一个资源作为平铺的 file 引入"""
    yaml_content = """name: ClassicTank
options:
  bundleIdPrefix: com.classic.tank
  deploymentTarget:
    iOS: "14.0"
targets:
  ClassicTank:
    type: application
    platform: iOS
    deploymentTarget: "14.0"
    sources:
      - path: ClassicTank/Sources
"""
    
    # 将资源目录中的每一个非隐藏文件以 file 引用平铺写入
    for f in sorted(resource_files):
        if f.startswith("."):
            continue
        yaml_content += f"      - path: ClassicTank/Resources/{f}\n"
        
    yaml_content += """    settings:
      INFOPLIST_FILE: ClassicTank/Sources/Info.plist
      PRODUCT_BUNDLE_IDENTIFIER: com.classic.tank
      MARKETING_VERSION: "1.0"
      CURRENT_PROJECT_VERSION: "1"
      IPHONEOS_DEPLOYMENT_TARGET: "14.0"
      TARGETED_DEVICE_FAMILY: "1,2" # 支持 iPhone 和 iPad
      SUPPORTED_INTERFACE_ORIENTATIONS: UIInterfaceOrientationPortrait # 竖屏运行
"""
    
    project_yml_path = "/Users/yd-sz-dn0588/Downloads/经典坦克creator/project.yml"
    with open(project_yml_path, "w", encoding="utf-8") as f:
        f.write(yaml_content)
    print(f"✅ 成功自动重构并写出 project.yml (共扁平引入了 {len(resource_files)} 个静态资源文件)")

def main():
    setup_directories()
    
    # 1. 转换 20 个关卡的 TMX 为 JSON
    tilemap_dir = os.path.join(COCOS_ASSETS_DIR, "resources/tilemap")
    if os.path.exists(tilemap_dir):
        for file in os.listdir(tilemap_dir):
            if file.endswith(".tmx"):
                src_path = os.path.join(tilemap_dir, file)
                dest_file = file.replace(".tmx", ".json")
                dest_path = os.path.join(IOS_RESOURCES_DIR, dest_file)
                convert_tmx_to_json(src_path, dest_path)
                
    # 2. 拷贝其他静态资源到 Resources 目录中
    copy_general_assets()
    
    # 3. 扫描已生成的 Resources 目录，动态构建最新的 project.yml
    all_resources = [f for f in os.listdir(IOS_RESOURCES_DIR) if os.path.isfile(os.path.join(IOS_RESOURCES_DIR, f))]
    generate_project_yaml(all_resources)
    
    print("🌟 资源转移、地图转换及 project.yml 动态生成全部圆满成功！")

if __name__ == "__main__":
    main()
