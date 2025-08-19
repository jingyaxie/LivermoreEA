"""
LivermoreEA Python主程序
提供LLM预测服务的API接口
"""

import json
import logging
import os
from datetime import datetime
from typing import Dict, Any

from fastapi import FastAPI, HTTPException, BackgroundTasks
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import uvicorn

from llm_integration.llm_predictor import LLMPredictor, MarketPrediction
from llm_integration.api_client import MockAPIClient


# 配置日志
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('logs/livermoreea.log'),
        logging.StreamHandler()
    ]
)

logger = logging.getLogger(__name__)

# 创建FastAPI应用
app = FastAPI(
    title="LivermoreEA LLM Service",
    description="基于利弗莫尔价格行为的LLM预测服务",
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

# 请求模型
class PredictionRequest(BaseModel):
    symbol: str
    timeframe: str
    market_data: Dict[str, Any]
    request_type: str = "market_prediction"
    parameters: Dict[str, Any] = {}

class HistoricalRequest(BaseModel):
    symbol: str
    timeframe: str
    start_date: str
    end_date: str
    request_type: str = "historical_predictions"

# 全局变量
llm_predictor = None

@app.on_event("startup")
async def startup_event():
    """应用启动事件"""
    global llm_predictor
    
    # 创建日志目录
    os.makedirs('logs', exist_ok=True)
    
    # 初始化LLM预测器
    try:
        # 使用模拟API客户端进行测试
        api_client = MockAPIClient()
        llm_predictor = LLMPredictor(
            api_url="http://mock.api",
            api_key="test_key",
            timeout=30
        )
        llm_predictor.api_client = api_client
        
        logger.info("LivermoreEA LLM服务启动成功")
    except Exception as e:
        logger.error(f"服务启动失败: {e}")
        raise

@app.get("/")
async def root():
    """根路径"""
    return {
        "message": "LivermoreEA LLM Service",
        "version": "1.0.0",
        "status": "running",
        "timestamp": datetime.now().isoformat()
    }

@app.get("/api/status")
async def get_status():
    """获取服务状态"""
    try:
        status = llm_predictor.get_model_status()
        return {
            "status": "success",
            "data": status,
            "timestamp": datetime.now().isoformat()
        }
    except Exception as e:
        logger.error(f"获取状态失败: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/api/health")
async def health_check():
    """健康检查"""
    try:
        is_healthy = llm_predictor.api_client.health_check()
        return {
            "status": "healthy" if is_healthy else "unhealthy",
            "timestamp": datetime.now().isoformat()
        }
    except Exception as e:
        logger.error(f"健康检查失败: {e}")
        return {
            "status": "unhealthy",
            "error": str(e),
            "timestamp": datetime.now().isoformat()
        }

@app.post("/api/predict")
async def predict(request: PredictionRequest):
    """市场预测接口"""
    try:
        logger.info(f"收到预测请求: {request.symbol} {request.timeframe}")
        
        # 获取预测
        prediction = llm_predictor.get_market_prediction(
            symbol=request.symbol,
            timeframe=request.timeframe,
            market_data=request.market_data
        )
        
        # 验证预测
        if not llm_predictor.validate_prediction(prediction):
            logger.warning(f"预测验证失败: {prediction}")
        
        # 构建响应
        response = {
            "status": "success",
            "timestamp": datetime.now().isoformat(),
            "prediction": {
                "direction": prediction.direction,
                "confidence": prediction.confidence,
                "target_price": prediction.target_price,
                "stop_loss": prediction.stop_loss,
                "time_horizon": prediction.time_horizon,
                "reasoning": prediction.reasoning
            }
        }
        
        logger.info(f"预测完成: {prediction.direction} (置信度: {prediction.confidence:.2f})")
        return response
        
    except Exception as e:
        logger.error(f"预测失败: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/api/historical")
async def get_historical_predictions(request: HistoricalRequest):
    """获取历史预测数据"""
    try:
        logger.info(f"收到历史数据请求: {request.symbol} {request.timeframe}")
        
        # 解析日期
        start_date = datetime.fromisoformat(request.start_date)
        end_date = datetime.fromisoformat(request.end_date)
        
        # 获取历史预测
        predictions = llm_predictor.get_historical_predictions(
            symbol=request.symbol,
            timeframe=request.timeframe,
            start_date=start_date,
            end_date=end_date
        )
        
        # 构建响应
        response = {
            "status": "success",
            "timestamp": datetime.now().isoformat(),
            "predictions": [
                {
                    "direction": p.direction,
                    "confidence": p.confidence,
                    "target_price": p.target_price,
                    "stop_loss": p.stop_loss,
                    "time_horizon": p.time_horizon,
                    "reasoning": p.reasoning,
                    "timestamp": p.timestamp.isoformat()
                }
                for p in predictions
            ]
        }
        
        logger.info(f"历史数据获取完成: {len(predictions)} 条记录")
        return response
        
    except Exception as e:
        logger.error(f"获取历史数据失败: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/api/accuracy/{symbol}/{timeframe}")
async def analyze_accuracy(symbol: str, timeframe: str, days: int = 30):
    """分析预测准确性"""
    try:
        logger.info(f"收到准确性分析请求: {symbol} {timeframe} {days}天")
        
        # 分析准确性
        accuracy_data = llm_predictor.analyze_prediction_accuracy(
            symbol=symbol,
            timeframe=timeframe,
            days=days
        )
        
        response = {
            "status": "success",
            "timestamp": datetime.now().isoformat(),
            "analysis": accuracy_data
        }
        
        logger.info(f"准确性分析完成: {accuracy_data.get('accuracy', 0):.2f}")
        return response
        
    except Exception as e:
        logger.error(f"准确性分析失败: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/api/rate-limit")
async def get_rate_limit_info():
    """获取速率限制信息"""
    try:
        rate_limit_info = llm_predictor.api_client.get_rate_limit_info()
        return {
            "status": "success",
            "timestamp": datetime.now().isoformat(),
            "rate_limit": rate_limit_info
        }
    except Exception as e:
        logger.error(f"获取速率限制信息失败: {e}")
        return {
            "status": "error",
            "error": str(e),
            "timestamp": datetime.now().isoformat()
        }

@app.post("/api/test")
async def test_prediction():
    """测试预测接口"""
    try:
        # 创建测试数据
        test_data = {
            "symbol": "XAUUSD",
            "timeframe": "H1",
            "market_data": {
                "current_price": 1950.50,
                "high": 1955.20,
                "low": 1948.30,
                "volume": 1000,
                "indicators": {
                    "atr": 15.5,
                    "rsi": 65.2,
                    "ma_fast": 1949.8,
                    "ma_slow": 1947.2
                }
            }
        }
        
        # 获取预测
        prediction = llm_predictor.get_market_prediction(
            symbol=test_data["symbol"],
            timeframe=test_data["timeframe"],
            market_data=test_data["market_data"]
        )
        
        return {
            "status": "success",
            "test_data": test_data,
            "prediction": {
                "direction": prediction.direction,
                "confidence": prediction.confidence,
                "reasoning": prediction.reasoning
            },
            "timestamp": datetime.now().isoformat()
        }
        
    except Exception as e:
        logger.error(f"测试预测失败: {e}")
        raise HTTPException(status_code=500, detail=str(e))

# 后台任务
def log_prediction(prediction: MarketPrediction, request_data: Dict[str, Any]):
    """记录预测日志"""
    try:
        log_entry = {
            "timestamp": datetime.now().isoformat(),
            "prediction": {
                "direction": prediction.direction,
                "confidence": prediction.confidence,
                "reasoning": prediction.reasoning
            },
            "request": request_data
        }
        
        with open("logs/predictions.log", "a") as f:
            f.write(json.dumps(log_entry) + "\n")
            
    except Exception as e:
        logger.error(f"记录预测日志失败: {e}")

if __name__ == "__main__":
    # 启动服务
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=8000,
        reload=True,
        log_level="info"
    )
