"""
API客户端模块
处理与LLM服务的HTTP通信
"""

import json
import logging
import time
from typing import Dict, Any, Optional
from datetime import datetime

import requests
import aiohttp
import asyncio


class APIClient:
    """API客户端类"""
    
    def __init__(self, api_url: str, api_key: str = None, timeout: int = 30, 
                 max_retries: int = 3):
        """
        初始化API客户端
        
        Args:
            api_url: API基础URL
            api_key: API密钥
            timeout: 超时时间（秒）
            max_retries: 最大重试次数
        """
        self.api_url = api_url.rstrip('/')
        self.api_key = api_key
        self.timeout = timeout
        self.max_retries = max_retries
        self.session = requests.Session()
        self.logger = logging.getLogger(__name__)
        
        # 设置默认请求头
        self.session.headers.update({
            'Content-Type': 'application/json',
            'User-Agent': 'LivermoreEA/1.0'
        })
        
        if api_key:
            self.session.headers.update({
                'Authorization': f'Bearer {api_key}'
            })
    
    def predict(self, data: Dict[str, Any]) -> Dict[str, Any]:
        """
        发送预测请求
        
        Args:
            data: 请求数据
            
        Returns:
            Dict[str, Any]: 响应数据
        """
        return self._make_request('POST', '/api/predict', data)
    
    def get_historical_predictions(self, data: Dict[str, Any]) -> Dict[str, Any]:
        """
        获取历史预测数据
        
        Args:
            data: 请求数据
            
        Returns:
            Dict[str, Any]: 响应数据
        """
        return self._make_request('POST', '/api/historical', data)
    
    def get_status(self) -> Dict[str, Any]:
        """
        获取服务状态
        
        Returns:
            Dict[str, Any]: 状态信息
        """
        return self._make_request('GET', '/api/status')
    
    def _make_request(self, method: str, endpoint: str, 
                     data: Optional[Dict[str, Any]] = None) -> Dict[str, Any]:
        """
        发送HTTP请求
        
        Args:
            method: HTTP方法
            endpoint: API端点
            data: 请求数据
            
        Returns:
            Dict[str, Any]: 响应数据
        """
        url = f"{self.api_url}{endpoint}"
        
        for attempt in range(self.max_retries):
            try:
                if method.upper() == 'GET':
                    response = self.session.get(url, timeout=self.timeout)
                else:
                    response = self.session.post(url, json=data, timeout=self.timeout)
                
                response.raise_for_status()
                
                result = response.json()
                self.logger.debug(f"API请求成功: {method} {endpoint}")
                return result
                
            except requests.exceptions.RequestException as e:
                self.logger.warning(f"API请求失败 (尝试 {attempt + 1}/{self.max_retries}): {e}")
                
                if attempt == self.max_retries - 1:
                    raise
                
                # 指数退避重试
                time.sleep(2 ** attempt)
        
        raise Exception("API请求失败，已达到最大重试次数")
    
    async def predict_async(self, data: Dict[str, Any]) -> Dict[str, Any]:
        """
        异步发送预测请求
        
        Args:
            data: 请求数据
            
        Returns:
            Dict[str, Any]: 响应数据
        """
        return await self._make_request_async('POST', '/api/predict', data)
    
    async def _make_request_async(self, method: str, endpoint: str, 
                                data: Optional[Dict[str, Any]] = None) -> Dict[str, Any]:
        """
        异步发送HTTP请求
        
        Args:
            method: HTTP方法
            endpoint: API端点
            data: 请求数据
            
        Returns:
            Dict[str, Any]: 响应数据
        """
        url = f"{self.api_url}{endpoint}"
        
        headers = {
            'Content-Type': 'application/json',
            'User-Agent': 'LivermoreEA/1.0'
        }
        
        if self.api_key:
            headers['Authorization'] = f'Bearer {self.api_key}'
        
        for attempt in range(self.max_retries):
            try:
                async with aiohttp.ClientSession() as session:
                    if method.upper() == 'GET':
                        async with session.get(url, headers=headers, 
                                             timeout=aiohttp.ClientTimeout(total=self.timeout)) as response:
                            response.raise_for_status()
                            result = await response.json()
                    else:
                        async with session.post(url, json=data, headers=headers,
                                              timeout=aiohttp.ClientTimeout(total=self.timeout)) as response:
                            response.raise_for_status()
                            result = await response.json()
                
                self.logger.debug(f"异步API请求成功: {method} {endpoint}")
                return result
                
            except Exception as e:
                self.logger.warning(f"异步API请求失败 (尝试 {attempt + 1}/{self.max_retries}): {e}")
                
                if attempt == self.max_retries - 1:
                    raise
                
                # 指数退避重试
                await asyncio.sleep(2 ** attempt)
        
        raise Exception("异步API请求失败，已达到最大重试次数")
    
    def health_check(self) -> bool:
        """
        健康检查
        
        Returns:
            bool: 服务是否健康
        """
        try:
            response = self._make_request('GET', '/api/health')
            return response.get('status') == 'healthy'
        except Exception as e:
            self.logger.error(f"健康检查失败: {e}")
            return False
    
    def get_rate_limit_info(self) -> Dict[str, Any]:
        """
        获取速率限制信息
        
        Returns:
            Dict[str, Any]: 速率限制信息
        """
        try:
            response = self._make_request('GET', '/api/rate-limit')
            return response
        except Exception as e:
            self.logger.error(f"获取速率限制信息失败: {e}")
            return {}
    
    def close(self):
        """关闭客户端连接"""
        if self.session:
            self.session.close()


class MockAPIClient(APIClient):
    """模拟API客户端，用于测试"""
    
    def __init__(self):
        super().__init__("http://mock.api")
    
    def predict(self, data: Dict[str, Any]) -> Dict[str, Any]:
        """模拟预测响应"""
        # 模拟LLM预测逻辑
        symbol = data.get('symbol', 'XAUUSD')
        timeframe = data.get('timeframe', 'H1')
        
        # 简单的模拟预测逻辑
        import random
        directions = ['BUY', 'SELL', 'HOLD']
        direction = random.choice(directions)
        confidence = random.uniform(0.5, 0.9)
        
        return {
            "status": "success",
            "timestamp": datetime.now().isoformat(),
            "prediction": {
                "direction": direction,
                "confidence": confidence,
                "target_price": None,
                "stop_loss": None,
                "time_horizon": "4H",
                "reasoning": f"基于{symbol} {timeframe}的技术分析，预测{direction}方向"
            }
        }
    
    def get_status(self) -> Dict[str, Any]:
        """模拟状态响应"""
        return {
            "status": "healthy",
            "model": "mock_livermore_model",
            "version": "1.0.0",
            "uptime": "24h"
        }
    
    def health_check(self) -> bool:
        """模拟健康检查"""
        return True
