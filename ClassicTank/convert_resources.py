import os
import xml.etree.ElementTree as ET
import base64
import gzip
import struct
import json
import shutil

# 定义源目录和目标目录
COCOS_ASSETS_DIR = "/Users/yd-sz-dn0588/Downloads/经典坦克creator/assets"
IOS_RESOURCES_DIR = "/Users/yd-sz-dn0588/Downloads/经典坦克creator/ClassicTank/Sources"

def setup_directories():
    """创建目标资源目录"""
    if not os.path.exists(IOS_RESOURCES_DIR):
        os.makedirs(IOS_RESOURCES_DIR)
        print(f"创建目标资源目录: {IOS_RESOURCES_DIR}")

def convert_tmx_to_json(tmx_path, json_path):
    """解析 TMX 压缩地图并转换为扁平的 JSON 文件"""
    try:
        tree = ET.parse(tmx_path)
        root = tree.getroot()
        
        # 读取地图基本属性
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
                
                # 获取编码的字节数据
                raw_text = data_node.text.strip()
                decoded_bytes = base64.b64decode(raw_text)
                
                # 如果是 gzip 压缩，则进行解压
                if compression == "gzip":
                    decompressed_bytes = gzip.decompress(decoded_bytes)
                else:
                    decompressed_bytes = decoded_bytes
                
                # TMX GID 是由 4 个字节组成的 unsigned int (小端)
                gids = []
                for i in range(0, len(decompressed_bytes), 4):
                    gid = struct.unpack("<I", decompressed_bytes[i:i+4])[0]
                    gids.append(gid)
                
                layers_data[layer_name] = gids
                
        # 组合输出 JSON 结构
        output = {
            "width": width,
            "height": height,
            "tilewidth": tilewidth,
            "tileheight": tileheight,
            "layers": layers_data
        }
        
        # 写入 JSON 文件
        with open(json_path, "w", encoding="utf-8") as f:
            json.dump(output, f, indent=4)
        print(f"成功转换地图: {os.path.basename(tmx_path)} -> {os.path.basename(json_path)}")
        
    except Exception as e:
        print(f"转换地图 {tmx_path} 失败: {e}")

def copy_general_assets():
    """拷贝通用的图片、音效、以及合图 plist"""
    # 1. 拷贝 landform.png
    landform_src = os.path.join(COCOS_ASSETS_DIR, "resources/tilemap/landform.png")
    if os.path.exists(landform_src):
        shutil.copy(landform_src, os.path.join(IOS_RESOURCES_DIR, "landform.png"))
        print("拷贝地图图集 landform.png")
        
    # 2. 拷贝图片合图 plist + png，以及通用 UI 图片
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
                print(f"拷贝图像资源: {f_name}")
                
    # 3. 拷贝音效资源
    sound_dir = os.path.join(COCOS_ASSETS_DIR, "sounds")
    if os.path.exists(sound_dir):
        for f_name in os.listdir(sound_dir):
            if f_name.endswith(".mp3") or f_name.endswith(".wav"):
                src = os.path.join(sound_dir, f_name)
                shutil.copy(src, os.path.join(IOS_RESOURCES_DIR, f_name))
                print(f"拷贝音效资源: {f_name}")

def main():
    setup_directories()
    
    # 转换 20 个关卡的 TMX
    tilemap_dir = os.path.join(COCOS_ASSETS_DIR, "resources/tilemap")
    if os.path.exists(tilemap_dir):
        for file in os.listdir(tilemap_dir):
            if file.endswith(".tmx"):
                src_path = os.path.join(tilemap_dir, file)
                # 修改后缀名为 .json
                dest_file = file.replace(".tmx", ".json")
                dest_path = os.path.join(IOS_RESOURCES_DIR, dest_file)
                convert_tmx_to_json(src_path, dest_path)
                
    # 拷贝其他静态资源
    copy_general_assets()
    print("资源转移与地图转换全部完成！")

if __name__ == "__main__":
    main()
