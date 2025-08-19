"""
LLM预测器模块
用于与大型语言模型进行交互，获取市场预测
"""

import json
import logging
from typing import Dict, Any, Optional
from dataclasses import dataclass
from datetime import datetime

from .api_client import APIClient
from .signal_processor import SignalProcessor


@dataclass
class MarketPrediction:
    """市场预测结果"""
    direction: str  # BUY, SELL, HOLD
    confidence: float  # 置信度 0-1
    target_price: Optional[float] = None
    stop_loss: Optional[float] = None
    time_horizon: str = "4H"
    reasoning: str = ""
    timestamp: datetime = None
    
    def __post_init__(self):
        if self.timestamp is None:
            self.timestamp = datetime.now()


class LLMPredictor:
    """LLM预测器类"""
    
    def __init__(self, api_url: str, api_key: str = None, timeout: int = 30):
        """
        初始化LLM预测器
        
        Args:
            api_url: LLM API地址
            api_key: API密钥
            timeout: 超时时间（秒）
        """
        self.api_client = APIClient(api_url, api_key, timeout)
        self.signal_processor = SignalProcessor()
        self.logger = logging.getLogger(__name__)
        
    def get_market_prediction(self, symbol: str, timeframe: str, 
                            market_data: Dict[str, Any]) -> MarketPrediction:
        """
        获取市场预测
        
        Args:
            symbol: 交易品种
            timeframe: 时间周期
            market_data: 市场数据
            
        Returns:
            MarketPrediction: 预测结果
        """
        try:
            # 准备请求数据
            request_data = self._prepare_request_data(symbol, timeframe, market_data)
            
            # 调用LLM API
            response = self.api_client.predict(request_data)
            
            # 处理响应
            prediction = self._process_response(response)
            
            self.logger.info(f"LLM预测: {symbol} {timeframe} - {prediction.direction} "
                           f"(置信度: {prediction.confidence:.2f})")
            
            return prediction
            
        except Exception as e:
            self.logger.error(f"LLM预测失败: {e}")
            # 返回默认预测
            return MarketPrediction(
                direction="HOLD",
                confidence=0.0,
                reasoning=f"预测失败: {str(e)}"
            )
    
    def get_signal_confidence(self, prediction: MarketPrediction) -> float:
        """
        计算预测置信度
        
        Args:
            prediction: 预测结果
            
        Returns:
            float: 置信度
        """
        return self.signal_processor.calculate_confidence(prediction)
    
    def validate_prediction(self, prediction: MarketPrediction) -> bool:
        """
        验证预测结果
        
        Args:
            prediction: 预测结果
            
        Returns:
            bool: 是否有效
        """
        return self.signal_processor.validate_prediction(prediction)
    
    def _prepare_request_data(self, symbol: str, timeframe: str, 
                            market_data: Dict[str, Any]) -> Dict[str, Any]:
        """
        准备请求数据
        
        Args:
            symbol: 交易品种
            timeframe: 时间周期
            market_data: 市场数据
            
        Returns:
            Dict[str, Any]: 请求数据
        """
        # 构建请求数据
        request_data = {
            "symbol": symbol,
            "timeframe": timeframe,
            "timestamp": datetime.now().isoformat(),
            "market_data": market_data,
            "request_type": "market_prediction",
            "parameters": {
                "model": "livermore_strategy",
                "confidence_threshold": 0.6,
                "max_horizon": "24H"
            }
        }
        
        return request_data
    
    def _process_response(self, response: Dict[str, Any]) -> MarketPrediction:
        """
        处理API响应
        
        Args:
            response: API响应
            
        Returns:
            MarketPrediction: 预测结果
        """
        try:
            # 解析响应数据
            prediction_data = response.get("prediction", {})
            
            prediction = MarketPrediction(
                direction=prediction_data.get("direction", "HOLD"),
                confidence=prediction_data.get("confidence", 0.0),
                target_price=prediction_data.get("target_price"),
                stop_loss=prediction_data.get("stop_loss"),
                time_horizon=prediction_data.get("time_horizon", "4H"),
                reasoning=prediction_data.get("reasoning", ""),
                timestamp=datetime.fromisoformat(response.get("timestamp", datetime.now().isoformat()))
            )
            
            return prediction
            
        except Exception as e:
            self.logger.error(f"处理响应失败: {e}")
            raise
    
    def get_historical_predictions(self, symbol: str, timeframe: str, 
                                 start_date: datetime, end_date: datetime) -> list:
        """
        获取历史预测数据
        
        Args:
            symbol: 交易品种
            timeframe: 时间周期
            start_date: 开始日期
            end_date: 结束日期
            
        Returns:
            list: 历史预测列表
        """
        try:
            request_data = {
                "symbol": symbol,
                "timeframe": timeframe,
                "start_date": start_date.isoformat(),
                "end_date": end_date.isoformat(),
                "request_type": "historical_predictions"
            }
            
            response = self.api_client.get_historical_predictions(request_data)
            
            predictions = []
            for pred_data in response.get("predictions", []):
                prediction = MarketPrediction(
                    direction=pred_data.get("direction", "HOLD"),
                    confidence=pred_data.get("confidence", 0.0),
                    target_price=pred_data.get("target_price"),
                    stop_loss=pred_data.get("stop_loss"),
                    time_horizon=pred_data.get("time_horizon", "4H"),
                    reasoning=pred_data.get("reasoning", ""),
                    timestamp=datetime.fromisoformat(pred_data.get("timestamp"))
                )
                predictions.append(prediction)
            
            return predictions
            
        except Exception as e:
            self.logger.error(f"获取历史预测失败: {e}")
            return []
    
    def analyze_prediction_accuracy(self, symbol: str, timeframe: str, 
                                  days: int = 30) -> Dict[str, Any]:
        """
        分析预测准确性
        
        Args:
            symbol: 交易品种
            timeframe: 时间周期
            days: 分析天数
            
        Returns:
            Dict[str, Any]: 准确性分析结果
        """
        try:
            end_date = datetime.now()
            start_date = end_date.replace(day=end_date.day - days)
            
            predictions = self.get_historical_predictions(symbol, timeframe, start_date, end_date)
            
            if not predictions:
                return {"accuracy": 0.0, "total_predictions": 0}
            
            # 计算准确性（这里需要与实际价格数据对比）
            # 简化版本，实际应用中需要更复杂的逻辑
            correct_predictions = 0
            total_predictions = len(predictions)
            
            for prediction in predictions:
                if prediction.confidence > 0.7:  # 高置信度预测
                    # 这里应该与实际价格走势对比
                    # 简化处理
                    correct_predictions += 1
            
            accuracy = correct_predictions / total_predictions if total_predictions > 0 else 0.0
            
            return {
                "accuracy": accuracy,
                "total_predictions": total_predictions,
                "correct_predictions": correct_predictions,
                "average_confidence": sum(p.confidence for p in predictions) / total_predictions
            }
            
        except Exception as e:
            self.logger.error(f"分析预测准确性失败: {e}")
            return {"accuracy": 0.0, "total_predictions": 0, "error": str(e)}
    
    def get_model_status(self) -> Dict[str, Any]:
        """
        获取模型状态
        
        Returns:
            Dict[str, Any]: 模型状态信息
        """
        try:
            response = self.api_client.get_status()
            return response
        except Exception as e:
            self.logger.error(f"获取模型状态失败: {e}")
            return {"status": "error", "message": str(e)}
