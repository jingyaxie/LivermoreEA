#!/usr/bin/env python3
"""
LivermoreEA 轻量级主程序
适用于低配置环境的简化版本
"""

import asyncio
import json
import logging
import os
import sqlite3
from pathlib import Path
from typing import Dict, Any

import uvicorn
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

# 配置日志
logging.basicConfig(
    level=logging.WARNING,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('logs/lightweight.log'),
        logging.StreamHandler()
    ]
)

logger = logging.getLogger(__name__)

# 加载配置
def load_config() -> Dict[str, Any]:
    """加载轻量级配置"""
    config_path = Path("config/lightweight_settings.json")
    if config_path.exists():
        with open(config_path, 'r', encoding='utf-8') as f:
            return json.load(f)
    else:
        # 默认配置
        return {
            "deployment_mode": "lightweight",
            "database": {"type": "sqlite", "sqlite_path": "data/livermoreea.db"},
            "cache": {"type": "memory"},
            "llm": {
                "enable_caching": True,
                "cache_ttl": 300,
                "max_concurrent_requests": 2
            },
            "monitoring": {"enabled": False, "log_level": "WARNING"},
            "trading": {
                "max_positions": 2,
                "max_daily_trades": 5,
                "enable_backtesting": False
            }
        }

config = load_config()

# 内存缓存 (轻量级)
class MemoryCache:
    def __init__(self):
        self.cache = {}
    
    def get(self, key: str):
        return self.cache.get(key)
    
    def set(self, key: str, value: Any, ttl: int = 300):
        self.cache[key] = {
            "value": value,
            "expires_at": asyncio.get_event_loop().time() + ttl
        }
    
    def delete(self, key: str):
        self.cache.pop(key, None)

# SQLite数据库 (轻量级)
class SQLiteDB:
    def __init__(self, db_path: str):
        self.db_path = db_path
        self.init_db()
    
    def init_db(self):
        """初始化数据库"""
        os.makedirs(os.path.dirname(self.db_path), exist_ok=True)
        
        with sqlite3.connect(self.db_path) as conn:
            conn.execute("""
                CREATE TABLE IF NOT EXISTS trades (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    symbol TEXT NOT NULL,
                    type TEXT NOT NULL,
                    volume REAL NOT NULL,
                    price REAL NOT NULL,
                    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
                )
            """)
            
            conn.execute("""
                CREATE TABLE IF NOT EXISTS signals (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    symbol TEXT NOT NULL,
                    signal_type TEXT NOT NULL,
                    confidence REAL NOT NULL,
                    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
                )
            """)
            
            conn.execute("""
                CREATE TABLE IF NOT EXISTS llm_predictions (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    symbol TEXT NOT NULL,
                    prediction TEXT NOT NULL,
                    confidence REAL NOT NULL,
                    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
                )
            """)
    
    def execute(self, query: str, params: tuple = ()):
        """执行SQL查询"""
        with sqlite3.connect(self.db_path) as conn:
            return conn.execute(query, params)
    
    def fetch_one(self, query: str, params: tuple = ()):
        """获取单条记录"""
        with sqlite3.connect(self.db_path) as conn:
            cursor = conn.execute(query, params)
            return cursor.fetchone()
    
    def fetch_all(self, query: str, params: tuple = ()):
        """获取所有记录"""
        with sqlite3.connect(self.db_path) as conn:
            cursor = conn.execute(query, params)
            return cursor.fetchall()

# 简化的LLM预测器
class LightweightLLMPredictor:
    def __init__(self, cache: MemoryCache):
        self.cache = cache
        self.api_key = os.getenv("OPENAI_API_KEY")
    
    async def predict(self, market_data: Dict[str, Any]) -> Dict[str, Any]:
        """简化的LLM预测"""
        cache_key = f"prediction_{hash(str(market_data))}"
        
        # 检查缓存
        cached_result = self.cache.get(cache_key)
        if cached_result:
            return cached_result["value"]
        
        # 模拟LLM预测 (实际使用时替换为真实API调用)
        prediction = {
            "signal": "HOLD",
            "confidence": 0.6,
            "reason": "市场波动性较低，建议观望",
            "risk_level": "LOW"
        }
        
        # 缓存结果
        self.cache.set(cache_key, prediction, ttl=300)
        
        return prediction

# 简化的风险管理器
class LightweightRiskManager:
    def __init__(self, db: SQLiteDB):
        self.db = db
        self.max_positions = config["trading"]["max_positions"]
        self.max_daily_trades = config["trading"]["max_daily_trades"]
    
    def check_risk(self, signal: Dict[str, Any]) -> Dict[str, Any]:
        """简化的风险检查"""
        # 检查当前持仓数量
        current_positions = self.db.fetch_one(
            "SELECT COUNT(*) FROM trades WHERE timestamp > datetime('now', '-1 day')"
        )[0]
        
        if current_positions >= self.max_daily_trades:
            return {"allowed": False, "reason": "达到每日最大交易次数"}
        
        # 检查信号置信度
        if signal.get("confidence", 0) < 0.5:
            return {"allowed": False, "reason": "信号置信度过低"}
        
        return {"allowed": True, "reason": "风险检查通过"}

# 创建FastAPI应用
app = FastAPI(
    title="LivermoreEA Lightweight",
    description="轻量级版本的LivermoreEA交易系统",
    version="1.0.0"
)

# 添加CORS中间件
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 初始化组件
cache = MemoryCache()
db = SQLiteDB(config["database"]["sqlite_path"])
llm_predictor = LightweightLLMPredictor(cache)
risk_manager = LightweightRiskManager(db)

# 数据模型
class MarketData(BaseModel):
    symbol: str
    price: float
    volume: float
    timestamp: str

class PredictionRequest(BaseModel):
    market_data: MarketData

# API端点
@app.get("/")
async def root():
    return {"message": "LivermoreEA Lightweight API", "mode": config["deployment_mode"]}

@app.get("/health")
async def health_check():
    return {
        "status": "healthy",
        "mode": config["deployment_mode"],
        "database": "connected",
        "cache": "active"
    }

@app.post("/api/predict")
async def predict_market(request: PredictionRequest):
    """市场预测API"""
    try:
        # 转换为字典格式
        market_data = request.market_data.dict()
        
        # LLM预测
        prediction = await llm_predictor.predict(market_data)
        
        # 风险检查
        risk_check = risk_manager.check_risk(prediction)
        
        # 保存预测记录
        db.execute(
            "INSERT INTO llm_predictions (symbol, prediction, confidence) VALUES (?, ?, ?)",
            (market_data["symbol"], prediction["signal"], prediction["confidence"])
        )
        
        return {
            "prediction": prediction,
            "risk_check": risk_check,
            "timestamp": market_data["timestamp"]
        }
    
    except Exception as e:
        logger.error(f"预测失败: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/api/trades")
async def get_trades(limit: int = 10):
    """获取交易记录"""
    try:
        trades = db.fetch_all(
            "SELECT * FROM trades ORDER BY timestamp DESC LIMIT ?",
            (limit,)
        )
        
        return {
            "trades": [
                {
                    "id": trade[0],
                    "symbol": trade[1],
                    "type": trade[2],
                    "volume": trade[3],
                    "price": trade[4],
                    "timestamp": trade[5]
                }
                for trade in trades
            ]
        }
    
    except Exception as e:
        logger.error(f"获取交易记录失败: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/api/signals")
async def get_signals(limit: int = 10):
    """获取信号记录"""
    try:
        signals = db.fetch_all(
            "SELECT * FROM signals ORDER BY timestamp DESC LIMIT ?",
            (limit,)
        )
        
        return {
            "signals": [
                {
                    "id": signal[0],
                    "symbol": signal[1],
                    "signal_type": signal[2],
                    "confidence": signal[3],
                    "timestamp": signal[4]
                }
                for signal in signals
            ]
        }
    
    except Exception as e:
        logger.error(f"获取信号记录失败: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/api/stats")
async def get_stats():
    """获取系统统计信息"""
    try:
        # 获取基本统计
        total_trades = db.fetch_one("SELECT COUNT(*) FROM trades")[0]
        total_signals = db.fetch_one("SELECT COUNT(*) FROM signals")[0]
        total_predictions = db.fetch_one("SELECT COUNT(*) FROM llm_predictions")[0]
        
        # 获取今日统计
        today_trades = db.fetch_one(
            "SELECT COUNT(*) FROM trades WHERE date(timestamp) = date('now')"
        )[0]
        
        return {
            "total_trades": total_trades,
            "total_signals": total_signals,
            "total_predictions": total_predictions,
            "today_trades": today_trades,
            "cache_size": len(cache.cache),
            "config": config
        }
    
    except Exception as e:
        logger.error(f"获取统计信息失败: {e}")
        raise HTTPException(status_code=500, detail=str(e))

if __name__ == "__main__":
    # 创建日志目录
    os.makedirs("logs", exist_ok=True)
    
    # 启动服务器
    uvicorn.run(
        "main_lightweight:app",
        host="0.0.0.0",
        port=8000,
        workers=1,  # 轻量级模式只使用1个worker
        log_level="warning"
    )
