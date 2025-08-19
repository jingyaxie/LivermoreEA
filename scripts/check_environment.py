#!/usr/bin/env python3
"""
环境检查脚本
检查LivermoreEA部署所需的所有依赖和环境
"""

import sys
import subprocess
import platform
import psutil
import requests
import json
from pathlib import Path

class EnvironmentChecker:
    def __init__(self):
        self.errors = []
        self.warnings = []
        self.success = []
    
    def check_python_version(self):
        """检查Python版本"""
        version = sys.version_info
        if version.major == 3 and version.minor >= 9:
            self.success.append(f"Python版本: {version.major}.{version.minor}.{version.micro}")
        else:
            self.errors.append(f"Python版本过低: {version.major}.{version.minor}.{version.micro}，需要3.9+")
    
    def check_system_resources(self):
        """检查系统资源"""
        # CPU核心数
        cpu_count = psutil.cpu_count()
        if cpu_count >= 4:
            self.success.append(f"CPU核心数: {cpu_count}")
        else:
            self.warnings.append(f"CPU核心数较少: {cpu_count}，推荐4+")
        
        # 内存
        memory = psutil.virtual_memory()
        memory_gb = memory.total / (1024**3)
        if memory_gb >= 8:
            self.success.append(f"内存: {memory_gb:.1f}GB")
        else:
            self.warnings.append(f"内存较少: {memory_gb:.1f}GB，推荐8GB+")
        
        # 磁盘空间
        disk = psutil.disk_usage('/')
        disk_gb = disk.free / (1024**3)
        if disk_gb >= 50:
            self.success.append(f"可用磁盘空间: {disk_gb:.1f}GB")
        else:
            self.warnings.append(f"磁盘空间不足: {disk_gb:.1f}GB，推荐50GB+")
    
    def check_network_connectivity(self):
        """检查网络连接"""
        try:
            # 检查互联网连接
            response = requests.get("https://www.google.com", timeout=5)
            if response.status_code == 200:
                self.success.append("互联网连接正常")
            else:
                self.warnings.append("互联网连接异常")
        except:
            self.errors.append("无法连接到互联网")
        
        # 检查MT5服务器连接
        try:
            response = requests.get("https://www.metatrader5.com", timeout=10)
            if response.status_code == 200:
                self.success.append("MT5服务器连接正常")
            else:
                self.warnings.append("MT5服务器连接异常")
        except:
            self.warnings.append("无法连接到MT5服务器")
    
    def check_python_packages(self):
        """检查Python包依赖"""
        required_packages = [
            "fastapi", "uvicorn", "requests", "pandas", "numpy",
            "psycopg2-binary", "redis", "python-dotenv", "pydantic"
        ]
        
        for package in required_packages:
            try:
                __import__(package.replace("-", "_"))
                self.success.append(f"Python包: {package}")
            except ImportError:
                self.errors.append(f"缺少Python包: {package}")
    
    def check_database_connection(self):
        """检查数据库连接"""
        try:
            import psycopg2
            # 这里需要实际的数据库连接信息
            self.warnings.append("数据库连接检查需要配置信息")
        except ImportError:
            self.errors.append("缺少PostgreSQL驱动: psycopg2")
    
    def check_mt5_installation(self):
        """检查MT5安装"""
        system = platform.system()
        if system == "Windows":
            mt5_paths = [
                "C:\\Program Files\\MetaTrader 5\\terminal64.exe",
                "C:\\Program Files (x86)\\MetaTrader 5\\terminal64.exe"
            ]
            mt5_found = any(Path(path).exists() for path in mt5_paths)
            if mt5_found:
                self.success.append("MT5已安装")
            else:
                self.errors.append("未找到MT5安装")
        else:
            self.warnings.append("MT5仅在Windows上运行")
    
    def check_api_keys(self):
        """检查API密钥配置"""
        env_file = Path(".env")
        if env_file.exists():
            self.success.append("环境配置文件存在")
        else:
            self.warnings.append("缺少.env配置文件")
    
    def run_all_checks(self):
        """运行所有检查"""
        print("🔍 开始环境检查...")
        print("=" * 50)
        
        self.check_python_version()
        self.check_system_resources()
        self.check_network_connectivity()
        self.check_python_packages()
        self.check_database_connection()
        self.check_mt5_installation()
        self.check_api_keys()
        
        # 输出结果
        print("\n✅ 成功项:")
        for item in self.success:
            print(f"  ✓ {item}")
        
        if self.warnings:
            print("\n⚠️  警告项:")
            for item in self.warnings:
                print(f"  ⚠ {item}")
        
        if self.errors:
            print("\n❌ 错误项:")
            for item in self.errors:
                print(f"  ✗ {item}")
        
        print("\n" + "=" * 50)
        
        if self.errors:
            print("❌ 环境检查失败，请解决上述错误后重试")
            return False
        elif self.warnings:
            print("⚠️  环境检查通过，但存在警告，建议解决")
            return True
        else:
            print("✅ 环境检查完全通过")
            return True

if __name__ == "__main__":
    checker = EnvironmentChecker()
    success = checker.run_all_checks()
    sys.exit(0 if success else 1)
