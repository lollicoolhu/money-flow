
import React, { useState } from 'react';
import { EncryptionService } from '../services/encryptionService';
import { DatabaseService } from '../services/databaseService';
import { User } from '../types';

interface AuthProps {
  onLogin: (user: User, key: string) => void;
  onSkipToLocal: () => void;
}

const Auth: React.FC<AuthProps> = ({ onLogin, onSkipToLocal }) => {
  const [isLogin, setIsLogin] = useState(true);
  const [username, setUsername] = useState('');
  const [password, setPassword] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<{message: string, type?: 'NOT_FOUND' | 'CONNECTION' | 'GENERAL'}>({ message: '' });

  const [showSettings, setShowSettings] = useState(false);
  const [isMockMode, setIsMockMode] = useState(DatabaseService.isMock);
  const [serverUrl, setServerUrl] = useState(DatabaseService.url);
  const [showGuide, setShowGuide] = useState(false);

  const toggleMockMode = () => {
    const next = !isMockMode;
    setIsMockMode(next);
    DatabaseService.setMockMode(next);
    setError({ message: '' });
  };

  const handleUrlChange = (url: string) => {
    setServerUrl(url);
    DatabaseService.setServerUrl(url);
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    
    setLoading(true);
    setError({ message: '' });

    try {
      if (isLogin) {
        const user = await DatabaseService.findUser(username);
        if (!user) {
          setError({ message: "未找到该账户，是否立即注册一个？", type: 'NOT_FOUND' });
          setLoading(false);
          return;
        }
        const key = await EncryptionService.deriveKey(password, user.salt);
        onLogin(user, key);
      } else {
        const salt = EncryptionService.generateSalt();
        const newUser: User = { username, salt };
        const key = await EncryptionService.deriveKey(password, salt);
        await DatabaseService.registerUser(newUser);
        onLogin(newUser, key);
      }
    } catch (err: any) {
      const isConnError = err.message.includes('无法连接');
      setError({ message: err.message, type: isConnError ? 'CONNECTION' : 'GENERAL' });
    } finally {
      setLoading(false);
    }
  };

  const serverCode = `// 极简部署 server.js (Node.js + Express)
const express = require('express');
const cors = require('cors');
const app = express();

app.use(cors());
app.use(express.json());

// 建议搭配 MongoDB 使用，以下为简易逻辑
const data = { users: [], vaults: {} };

app.get('/api/auth/user', (req, res) => {
  const user = data.users.find(u => u.username === req.query.username);
  res.json(user || null);
});

app.post('/api/auth/register', (req, res) => {
  data.users.push(req.body);
  res.json({ success: true });
});

app.get('/api/vault', (req, res) => {
  res.json(data.vaults[req.query.username] || null);
});

app.post('/api/vault/save', (req, res) => {
  data.vaults[req.body.username] = req.body;
  res.json({ success: true });
});

app.listen(3000, () => console.log('服务已在端口 3000 启动'));`;

  return (
    <div className="min-h-screen flex items-center justify-center bg-[#0a0c10] overflow-hidden relative font-sans">
      <div className="absolute inset-0 opacity-40 pointer-events-none">
        <div className="absolute top-[-10%] left-[-10%] w-[60%] h-[60%] bg-blue-500/10 rounded-full blur-[160px] animate-pulse"></div>
        <div className="absolute bottom-[-10%] right-[-10%] w-[60%] h-[60%] bg-indigo-500/10 rounded-full blur-[160px]"></div>
      </div>

      <div className="w-full max-w-md p-10 bg-white/[0.03] backdrop-blur-3xl rounded-[2.5rem] border border-white/10 shadow-[0_32px_64px_-16px_rgba(0,0,0,0.5)] relative z-10 mx-4 animate-in zoom-in-95 duration-500">
        <div className="text-center mb-10">
          <div className="w-16 h-16 bg-gradient-to-br from-blue-400 to-indigo-600 rounded-[1.25rem] flex items-center justify-center mx-auto mb-6 shadow-xl shadow-blue-500/20">
            <svg className="w-8 h-8 text-white" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2.5" d="M12 15v2m-6 4h12a2 2 0 002-2v-6a2 2 0 00-2-2H6a2 2 0 00-2 2v6a2 2 0 002 2zm10-10V7a4 4 0 00-8 0v4h8z" />
            </svg>
          </div>
          <h1 className="text-2xl font-bold text-white tracking-tight text-center">MoneyFlow <span className="text-blue-400">Secure</span></h1>
          <p className="text-slate-500 text-sm mt-2 font-medium">您的财务数据已受到全加密保护</p>
        </div>

        <form onSubmit={handleSubmit} className="space-y-5">
          <div className="space-y-1.5">
            <label className="text-[10px] uppercase tracking-widest font-bold text-slate-500 ml-1">Account</label>
            <input required type="text" value={username} onChange={e => setUsername(e.target.value)} placeholder="账户名称" className="w-full px-5 py-3.5 bg-white/5 border border-white/5 rounded-2xl text-white outline-none focus:ring-1 focus:ring-blue-500/50 transition-all placeholder:text-slate-700" />
          </div>
          <div className="space-y-1.5">
            <label className="text-[10px] uppercase tracking-widest font-bold text-slate-500 ml-1">Password</label>
            <input required type="password" value={password} onChange={e => setPassword(e.target.value)} placeholder="安全访问密码" className="w-full px-5 py-3.5 bg-white/5 border border-white/5 rounded-2xl text-white outline-none focus:ring-1 focus:ring-blue-500/50 transition-all placeholder:text-slate-700" />
          </div>
          
          {error.message && (
            <div className={`p-4 rounded-2xl text-xs font-semibold border animate-in slide-in-from-top-2 duration-200 ${
              error.type === 'NOT_FOUND' ? 'bg-amber-500/10 border-amber-500/20 text-amber-400' : 
              error.type === 'CONNECTION' ? 'bg-blue-500/10 border-blue-500/20 text-blue-400' : 
              'bg-rose-500/10 border-rose-500/20 text-rose-400'
            }`}>
              <div className="flex flex-col gap-3">
                 <div className="flex items-start gap-2">
                    <p className="flex-1 leading-relaxed">{error.message}</p>
                 </div>
                 <div className="flex gap-2">
                   {error.type === 'NOT_FOUND' && (
                     <button type="button" onClick={() => setIsLogin(false)} className="px-3 py-1 bg-white/10 rounded-lg hover:bg-white/20 transition-colors">去注册</button>
                   )}
                   {error.type === 'CONNECTION' && (
                     <button type="button" onClick={toggleMockMode} className="px-3 py-1 bg-white/10 rounded-lg hover:bg-white/20 transition-colors">切换至演示模式</button>
                   )}
                 </div>
              </div>
            </div>
          )}

          <button disabled={loading} type="submit" className="w-full py-4 bg-blue-600 text-white rounded-2xl font-bold shadow-lg shadow-blue-600/20 hover:bg-blue-500 active:scale-[0.98] transition-all disabled:opacity-30">
            {loading ? "同步中..." : (isLogin ? '开启安全同步' : '创建新账户')}
          </button>
        </form>

        <div className="mt-8 space-y-3">
          <button 
            onClick={() => setShowSettings(!showSettings)}
            className="w-full text-center py-2 text-slate-600 hover:text-slate-400 text-[10px] uppercase font-bold tracking-widest flex items-center justify-center gap-2 transition-colors"
          >
            <span>{showSettings ? '隐藏高级设置' : '高级连接设置'}</span>
            <svg className={`w-3 h-3 transition-transform ${showSettings ? 'rotate-180' : ''}`} fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth="3" d="M19 9l-7 7-7-7" /></svg>
          </button>

          {showSettings && (
            <div className="p-5 bg-white/[0.02] border border-white/5 rounded-3xl space-y-4 animate-in fade-in slide-in-from-top-2 duration-300">
               <div className="space-y-1.5">
                  <div className="flex justify-between items-end mb-1 px-1">
                    <label className="text-[9px] font-black text-slate-500 uppercase tracking-tighter">Server Address</label>
                    <button onClick={() => setShowGuide(true)} className="text-[9px] text-blue-500 font-bold hover:underline">部署指南</button>
                  </div>
                  <input 
                    type="text" 
                    value={serverUrl} 
                    onChange={e => handleUrlChange(e.target.value)}
                    placeholder="http://..."
                    className="w-full px-4 py-2 bg-black/20 border border-white/5 rounded-xl text-xs text-slate-300 outline-none focus:border-blue-500/30 transition-all"
                  />
               </div>
               
               <div className="flex items-center justify-between pt-1">
                  <div className="flex flex-col">
                    <span className="text-[10px] font-bold text-slate-400">演示模式</span>
                    <span className="text-[8px] text-slate-600 font-medium">使用浏览器本地存储模拟云端</span>
                  </div>
                  <button onClick={toggleMockMode} className={`w-9 h-5 rounded-full p-1 transition-colors duration-300 ${isMockMode ? 'bg-blue-600' : 'bg-slate-800'}`}>
                    <div className={`w-3 h-3 bg-white rounded-full transition-transform duration-300 ${isMockMode ? 'translate-x-4' : 'translate-x-0'}`}></div>
                  </button>
               </div>
            </div>
          )}
          
          {!showSettings && (
            <button onClick={onSkipToLocal} className="w-full py-3 text-slate-600 rounded-2xl font-bold hover:text-slate-400 transition-colors text-[10px] uppercase tracking-[0.2em]">
              离线匿名使用
            </button>
          )}
        </div>
      </div>

      {showGuide && (
        <div className="fixed inset-0 bg-black/80 backdrop-blur-md z-[100] flex items-center justify-center p-6 animate-in fade-in duration-300">
           <div className="w-full max-w-2xl bg-[#0d1117] border border-white/10 rounded-[2rem] overflow-hidden shadow-2xl animate-in zoom-in-95 duration-300">
              <div className="p-6 border-b border-white/5 flex items-center justify-between bg-white/[0.02]">
                 <div className="flex items-center gap-3">
                   <div className="w-8 h-8 bg-emerald-500/10 text-emerald-500 rounded-lg flex items-center justify-center">
                      <svg className="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2.5" d="M13 16h-1v-4h-1m1-4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z" /></svg>
                   </div>
                   <h3 className="text-lg font-bold text-white">自建后端部署教程</h3>
                 </div>
                 <button onClick={() => setShowGuide(false)} className="p-2 text-slate-500 hover:text-white transition-colors">
                    <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2.5" d="M6 18L18 6M6 6l18 18" /></svg>
                 </button>
              </div>
              <div className="p-8 space-y-6 overflow-y-auto max-h-[70vh]">
                 <div className="space-y-3">
                    <h4 className="text-blue-400 text-sm font-bold uppercase tracking-wider">第一步：环境准备</h4>
                    <p className="text-slate-400 text-xs leading-relaxed">安装 Node.js 后，在服务器新建文件夹并执行：</p>
                    <pre className="p-4 bg-black/40 rounded-xl text-emerald-400 text-[11px] font-mono border border-white/5 overflow-x-auto">npm init -y && npm install express cors mongodb</pre>
                 </div>
                 
                 <div className="space-y-3">
                    <h4 className="text-blue-400 text-sm font-bold uppercase tracking-wider">第二步：创建 server.js</h4>
                    <p className="text-slate-400 text-xs leading-relaxed">将以下极简逻辑保存为 server.js (生产环境建议接入数据库)：</p>
                    <pre className="p-4 bg-black/40 rounded-xl text-slate-300 text-[10px] font-mono border border-white/5 overflow-x-auto leading-relaxed">
                      {serverCode}
                    </pre>
                 </div>

                 <div className="space-y-3">
                    <h4 className="text-blue-400 text-sm font-bold uppercase tracking-wider">第三步：启动并配置</h4>
                    <p className="text-slate-400 text-xs leading-relaxed">运行 <code className="text-blue-300">node server.js</code> 并在 MoneyFlow 设置中填入您的服务器 IP 即可同步。</p>
                 </div>
              </div>
              <div className="p-6 bg-white/[0.02] border-t border-white/5 text-center">
                 <button onClick={() => setShowGuide(false)} className="px-10 py-3 bg-white/10 hover:bg-white/20 text-white rounded-xl font-bold transition-all">我明白了</button>
              </div>
           </div>
        </div>
      )}
    </div>
  );
};

export default Auth;
