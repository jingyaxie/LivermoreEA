#!/usr/bin/env python3
"""
MT5 EA安装脚本
自动将LivermoreEA复制到MT5的Experts目录
"""

import os
import shutil
import sys
import platform
from pathlib import Path

class MT5EAInstaller:
    def __init__(self):
        self.mt5_paths = self._get_mt5_paths()
        self.project_root = Path(__file__).parent.parent
        
    def _get_mt5_paths(self):
        """获取MT5安装路径"""
        system = platform.system()
        paths = []
        
        if system == "Windows":
            # Windows MT5路径
            windows_paths = [
                "C:\\Users\\{}\\AppData\\Roaming\\MetaQuotes\\Terminal\\Common\\Files",
                "C:\\Program Files\\MetaTrader 5\\MQL5",
                "C:\\Program Files (x86)\\MetaTrader 5\\MQL5"
            ]
            
            # 获取当前用户名
            username = os.getenv('USERNAME', '')
            for path in windows_paths:
                if '{' in path:
                    path = path.format(username)
                if Path(path).exists():
                    paths.append(Path(path))
        elif system == "Darwin":
            # macOS MT5路径 (如果使用Wine)
            mac_paths = [
                os.path.expanduser("~/Library/Application Support/MetaQuotes/Terminal/Common/Files"),
                "/Applications/MetaTrader 5.app/Contents/MQL5"
            ]
            for path in mac_paths:
                if Path(path).exists():
                    paths.append(Path(path))
        else:
            # Linux MT5路径 (如果使用Wine)
            linux_paths = [
                os.path.expanduser("~/.wine/drive_c/Program Files/MetaTrader 5/MQL5"),
                os.path.expanduser("~/.wine/drive_c/Program Files (x86)/MetaTrader 5/MQL5")
            ]
            for path in linux_paths:
                if Path(path).exists():
                    paths.append(Path(path))
        
        return paths
    
    def find_mt5_installation(self):
        """查找MT5安装"""
        if not self.mt5_paths:
            print("❌ 未找到MT5安装")
            print("请确保MT5已正确安装")
            return None
        
        print("🔍 找到的MT5路径:")
        for i, path in enumerate(self.mt5_paths, 1):
            print(f"  {i}. {path}")
        
        if len(self.mt5_paths) == 1:
            return self.mt5_paths[0]
        
        # 让用户选择
        while True:
            try:
                choice = int(input(f"请选择MT5路径 (1-{len(self.mt5_paths)}): "))
                if 1 <= choice <= len(self.mt5_paths):
                    return self.mt5_paths[choice - 1]
                else:
                    print("无效选择，请重试")
            except ValueError:
                print("请输入数字")
    
    def install_ea(self, mt5_path):
        """安装EA文件"""
        print(f"📁 安装到: {mt5_path}")
        
        # 源文件路径
        source_experts = self.project_root / "src" / "mql5" / "Experts"
        source_include = self.project_root / "src" / "mql5" / "Include"
        source_config = self.project_root / "config"
        
        # 目标路径
        target_experts = mt5_path / "Experts"
        target_include = mt5_path / "Include"
        target_files = mt5_path / "Files"
        
        try:
            # 创建目录
            target_experts.mkdir(parents=True, exist_ok=True)
            target_include.mkdir(parents=True, exist_ok=True)
            target_files.mkdir(parents=True, exist_ok=True)
            
            # 复制EA文件
            print("📋 复制EA文件...")
            if source_experts.exists():
                for file in source_experts.glob("*.mq5"):
                    shutil.copy2(file, target_experts)
                    print(f"  ✓ {file.name}")
            
            # 复制Include文件
            print("📋 复制Include文件...")
            if source_include.exists():
                for file in source_include.glob("*.mqh"):
                    shutil.copy2(file, target_include)
                    print(f"  ✓ {file.name}")
            
            # 复制配置文件
            print("📋 复制配置文件...")
            if source_config.exists():
                config_dir = target_files / "LivermoreEA"
                config_dir.mkdir(exist_ok=True)
                
                for file in source_config.glob("*.json"):
                    shutil.copy2(file, config_dir)
                    print(f"  ✓ {file.name}")
            
            print("✅ EA安装完成！")
            return True
            
        except Exception as e:
            print(f"❌ 安装失败: {e}")
            return False
    
    def verify_installation(self, mt5_path):
        """验证安装"""
        print("🔍 验证安装...")
        
        target_experts = mt5_path / "Experts"
        target_include = mt5_path / "Include"
        target_files = mt5_path / "Files" / "LivermoreEA"
        
        # 检查EA文件
        ea_file = target_experts / "LivermoreEA.mq5"
        if ea_file.exists():
            print(f"  ✓ EA文件: {ea_file.name}")
        else:
            print(f"  ❌ 缺少EA文件")
            return False
        
        # 检查Include文件
        include_files = ["StrategyEngine.mqh", "RiskManager.mqh", "SignalGenerator.mqh", 
                        "OrderManager.mqh", "ParameterManager.mqh", "ReportGenerator.mqh"]
        for include_file in include_files:
            file_path = target_include / include_file
            if file_path.exists():
                print(f"  ✓ Include文件: {include_file}")
            else:
                print(f"  ❌ 缺少Include文件: {include_file}")
                return False
        
        # 检查配置文件
        config_files = ["settings.json", "timeframe_config.json", "risk_config.json"]
        for config_file in config_files:
            file_path = target_files / config_file
            if file_path.exists():
                print(f"  ✓ 配置文件: {config_file}")
            else:
                print(f"  ❌ 缺少配置文件: {config_file}")
                return False
        
        print("✅ 安装验证通过！")
        return True
    
    def create_shortcut(self, mt5_path):
        """创建快捷方式"""
        print("🔗 创建快捷方式...")
        
        # 这里可以添加创建桌面快捷方式的代码
        # 具体实现取决于操作系统
        
        print("📝 手动启动步骤:")
        print("1. 打开MetaTrader 5")
        print("2. 在导航器中找到'LivermoreEA'")
        print("3. 拖拽到图表上或双击运行")
    
    def run(self):
        """运行安装程序"""
        print("🚀 LivermoreEA MT5安装程序")
        print("=" * 40)
        
        # 查找MT5安装
        mt5_path = self.find_mt5_installation()
        if not mt5_path:
            return False
        
        # 安装EA
        if not self.install_ea(mt5_path):
            return False
        
        # 验证安装
        if not self.verify_installation(mt5_path):
            return False
        
        # 创建快捷方式
        self.create_shortcut(mt5_path)
        
        print("\n🎉 安装完成！")
        print("📝 下一步:")
        print("1. 重启MetaTrader 5")
        print("2. 配置EA参数")
        print("3. 在模拟账户中测试")
        
        return True

if __name__ == "__main__":
    installer = MT5EAInstaller()
    success = installer.run()
    sys.exit(0 if success else 1)
