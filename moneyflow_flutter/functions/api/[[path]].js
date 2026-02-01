// Cloudflare Pages Function - API 代理
// 处理所有 /api/* 路径的请求

export async function onRequest(context) {
  const { request, env } = context;
  const url = new URL(request.url);
  
  // CORS 头配置
  const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization, X-Requested-With, Accept, Origin',
    'Access-Control-Max-Age': '86400',
  };
  
  // 处理 OPTIONS 预检请求
  if (request.method === 'OPTIONS') {
    return new Response(null, {
      status: 200,
      headers: corsHeaders,
    });
  }
  
  // 健康检查
  if (url.pathname === '/api/health' || url.pathname === '/api/') {
    return new Response(JSON.stringify({
      service: 'MoneyFlow Pages Function Proxy',
      version: '1.0.0',
      timestamp: new Date().toISOString(),
      target: 'https://bwhpass.2010100.xyz:2087',
      method: request.method,
      path: url.pathname,
    }), {
      status: 200,
      headers: {
        'Content-Type': 'application/json',
        ...corsHeaders,
      },
    });
  }
  
  try {
    // 构建目标 URL
    // 移除 /api 前缀，因为后端已经包含 /api
    const apiPath = url.pathname.replace('/api', '/api');
    
    // 使用 HTTPS 2087 端口
    let targetUrl = `https://bwhpass.2010100.xyz:2087${apiPath}${url.search}`;
    
    console.log(`Pages Function proxying: ${request.method} ${targetUrl}`);
    
    // 准备请求头
    const proxyHeaders = new Headers();
    
    // 复制安全的请求头
    const safeHeaders = [
      'content-type',
      'authorization',
      'x-requested-with',
      'accept',
      'accept-language',
      'cache-control'
    ];
    
    safeHeaders.forEach(header => {
      const value = request.headers.get(header);
      if (value) {
        proxyHeaders.set(header, value);
      }
    });
    
    // 添加代理标识
    proxyHeaders.set('User-Agent', 'MoneyFlow-Pages-Function/1.0');
    proxyHeaders.set('X-Forwarded-For', request.headers.get('CF-Connecting-IP') || 'unknown');
    
    // 发送代理请求
    const response = await fetch(targetUrl, {
      method: request.method,
      headers: proxyHeaders,
      body: request.method !== 'GET' && request.method !== 'HEAD' 
        ? request.body 
        : undefined,
    });
    
    // 获取响应内容
    const responseBody = await response.text();
    
    console.log(`Response: ${response.status} ${response.statusText}`);
    
    // 创建响应
    return new Response(responseBody, {
      status: response.status,
      statusText: response.statusText,
      headers: {
        ...corsHeaders,
        'Content-Type': response.headers.get('Content-Type') || 'application/json',
        'X-Proxy-Source': 'Pages Function',
        'X-Proxy-Target': targetUrl,
        'X-Proxy-Status': response.status.toString(),
      },
    });
    
  } catch (error) {
    console.error('Pages Function proxy error:', error);
    
    return new Response(JSON.stringify({
      success: false,
      error: 'Proxy Error',
      message: error.message,
      timestamp: new Date().toISOString(),
      service: 'Pages Function Proxy',
    }), {
      status: 500,
      headers: {
        'Content-Type': 'application/json',
        ...corsHeaders,
      },
    });
  }
}