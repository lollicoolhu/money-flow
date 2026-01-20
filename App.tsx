
import React, { useState, useEffect, useCallback, useRef } from 'react';
import Layout, { ViewType } from './components/Layout';
import Dashboard from './components/Dashboard';
import AccountSection from './components/AccountSection';
import TransactionSection from './components/TransactionSection';
import SystemLedger from './components/SystemLedger';
import Auth from './components/Auth';
import { Account, Transaction, TransactionType, User, AppData, EncryptedVault } from './types';
import { getFinancialInsights } from './services/geminiService';
import { EncryptionService } from './services/encryptionService';
import { DatabaseService } from './services/databaseService';

const App: React.FC = () => {
  const [mode, setMode] = useState<'local' | 'cloud' | 'auth'>('auth');
  const [currentUser, setCurrentUser] = useState<User | null>(null);
  const [sessionKey, setSessionKey] = useState<string | null>(null);
  const [activeView, setActiveView] = useState<ViewType>('dashboard');
  
  const [accounts, setAccounts] = useState<Account[]>([]);
  const [transactions, setTransactions] = useState<Transaction[]>([]);
  const [isDataLoaded, setIsDataLoaded] = useState(false);
  const [isSaving, setIsSaving] = useState(false);
  const [dbStatus, setDbStatus] = useState<'connected' | 'syncing' | 'error'>('connected');

  const fileInputRef = useRef<HTMLInputElement>(null);
  const [aiInsight, setAiInsight] = useState<string>("正在分析您的财务状况...");
  const [confirmation, setConfirmation] = useState<{
    show: boolean; title: string; message: string; onConfirm: () => void; type: 'danger' | 'info';
  }>({ show: false, title: '', message: '', onConfirm: () => {}, type: 'info' });

  const getLocalBackup = useCallback(() => {
    const raw = localStorage.getItem('MF_LOCAL_DATA');
    if (!raw) return null;
    try {
      const data = JSON.parse(raw);
      if (data.accounts?.length > 0 || data.transactions?.length > 0) return data;
    } catch (e) { return null; }
    return null;
  }, []);

  const startLocalMode = useCallback(() => {
    const localData = getLocalBackup();
    if (localData) {
      setAccounts(localData.accounts || []);
      setTransactions(localData.transactions || []);
    }
    setMode('local');
    localStorage.setItem('MF_LAST_MODE', 'local');
    setIsDataLoaded(true);
  }, [getLocalBackup]);

  useEffect(() => {
    if (localStorage.getItem('MF_LAST_MODE') === 'local') startLocalMode();
  }, [startLocalMode]);

  const handleLogin = useCallback(async (user: User, key: string) => {
    try {
      setDbStatus('syncing');
      setCurrentUser(user);
      setSessionKey(key);
      setMode('cloud');
      
      const cloudVault = await DatabaseService.getVault(user.username);
      
      if (cloudVault) {
        const decrypted: AppData = await EncryptionService.decrypt(cloudVault, key);
        setAccounts(decrypted.accounts || []);
        setTransactions(decrypted.transactions || []);
      } else {
        const localData = getLocalBackup();
        if (localData) {
          setTimeout(() => {
            setConfirmation({
              show: true,
              title: '✨ 同步旧数据',
              message: `我们在本地发现了 ${localData.accounts.length} 个账户。是否要将它们同步到您的云端账号 “${user.username}”？`,
              type: 'info',
              onConfirm: () => {
                setAccounts(localData.accounts);
                setTransactions(localData.transactions || []);
                setConfirmation(prev => ({ ...prev, show: false }));
                localStorage.removeItem('MF_LOCAL_DATA');
              }
            });
          }, 500);
        }
      }
      
      setIsDataLoaded(true);
      setDbStatus('connected');
    } catch (err: any) {
      setDbStatus('error');
      alert(`数据加载异常: ${err.message}`);
    }
  }, [getLocalBackup]);

  const handleLogout = () => {
    setCurrentUser(null);
    setSessionKey(null);
    setAccounts([]);
    setTransactions([]);
    setIsDataLoaded(false);
    setMode('auth');
    localStorage.removeItem('MF_LAST_MODE');
  };

  useEffect(() => {
    if (!isDataLoaded) return;

    const saveData = async () => {
      setIsSaving(true);
      try {
        const data: AppData = { accounts, transactions };
        if (mode === 'cloud' && currentUser && sessionKey) {
          setDbStatus('syncing');
          const encrypted = await EncryptionService.encrypt(data, sessionKey);
          await DatabaseService.saveVault(currentUser.username, encrypted);
          setDbStatus('connected');
        } else if (mode === 'local') {
          localStorage.setItem('MF_LOCAL_DATA', JSON.stringify(data));
        }
        setIsSaving(false);
      } catch (err) {
        setDbStatus('error');
        setIsSaving(false);
      }
    };

    const timer = setTimeout(saveData, 2000);
    return () => clearTimeout(timer);
  }, [accounts, transactions, mode, currentUser, sessionKey, isDataLoaded]);

  useEffect(() => {
    if (isDataLoaded && (transactions.length > 0 || accounts.length > 0)) {
      const fetchInsights = async () => {
        try {
          const insight = await getFinancialInsights(transactions, accounts);
          setAiInsight(insight);
        } catch (err) { setAiInsight("继续保持良好的财务记录。"); }
      };
      const timer = setTimeout(fetchInsights, 5000);
      return () => clearTimeout(timer);
    }
  }, [transactions.length, accounts.length, isDataLoaded]);

  const addAccount = (acc: Omit<Account, 'id'>) => setAccounts([...accounts, { ...acc, id: Date.now().toString() }]);
  
  const updateAccount = (id: string, fields: Partial<Account>) => {
    setAccounts(prev => prev.map(a => a.id === id ? { ...a, ...fields } : a));
  };

  const deleteAccount = (id: string) => {
    setAccounts(prev => prev.filter(a => a.id !== id));
    setTransactions(prev => prev.filter(t => t.accountId !== id && t.toAccountId !== id));
  };

  const addTransaction = (tx: Omit<Transaction, 'id'>) => {
    const newTx = { ...tx, id: Date.now().toString() } as Transaction;
    setAccounts(prev => prev.map(acc => {
      let b = acc.balance;
      if (acc.id === tx.accountId) {
        if (tx.type === TransactionType.EXPENSE) b -= tx.amount;
        else if (tx.type === TransactionType.INCOME) b += tx.amount;
        else if (tx.type === TransactionType.TRANSFER) b -= tx.amount;
      }
      if (tx.type === TransactionType.TRANSFER && acc.id === tx.toAccountId) b += tx.amount;
      return { ...acc, balance: Number(b.toFixed(2)) };
    }));
    setTransactions(prev => [newTx, ...prev]);
  };

  const deleteTransaction = (txId: string) => {
    const tx = transactions.find(t => t.id === txId);
    if (!tx) return;

    setAccounts(prev => prev.map(acc => {
      let b = acc.balance;
      if (acc.id === tx.accountId) {
        if (tx.type === TransactionType.EXPENSE) b += tx.amount;
        else if (tx.type === TransactionType.INCOME) b -= tx.amount;
        else if (tx.type === TransactionType.TRANSFER) b += tx.amount;
      }
      if (tx.type === TransactionType.TRANSFER && acc.id === tx.toAccountId) b -= tx.amount;
      return { ...acc, balance: Number(b.toFixed(2)) };
    }));

    setTransactions(prev => prev.filter(t => t.id !== txId));
  };

  const updateTransaction = (txId: string, newTxData: Omit<Transaction, 'id'>) => {
    const oldTx = transactions.find(t => t.id === txId);
    if (!oldTx) return;

    // 逻辑：先撤回老交易对余额的影响，再应用新交易的影响
    setAccounts(prev => prev.map(acc => {
      let b = acc.balance;
      
      // 1. 撤回老交易
      if (acc.id === oldTx.accountId) {
        if (oldTx.type === TransactionType.EXPENSE) b += oldTx.amount;
        else if (oldTx.type === TransactionType.INCOME) b -= oldTx.amount;
        else if (oldTx.type === TransactionType.TRANSFER) b += oldTx.amount;
      }
      if (oldTx.type === TransactionType.TRANSFER && acc.id === oldTx.toAccountId) b -= oldTx.amount;

      // 2. 应用新交易
      if (acc.id === newTxData.accountId) {
        if (newTxData.type === TransactionType.EXPENSE) b -= newTxData.amount;
        else if (newTxData.type === TransactionType.INCOME) b += newTxData.amount;
        else if (newTxData.type === TransactionType.TRANSFER) b -= newTxData.amount;
      }
      if (newTxData.type === TransactionType.TRANSFER && acc.id === newTxData.toAccountId) b += newTxData.amount;

      return { ...acc, balance: Number(b.toFixed(2)) };
    }));

    setTransactions(prev => prev.map(t => t.id === txId ? { ...newTxData, id: txId } : t));
  };

  const recordBalance = (accountId: string, manual: number) => {
    setAccounts(prev => prev.map(a => a.id === accountId ? { ...a, recordedBalance: manual } : a));
  };

  const settleAll = () => {
    const newTxs: Transaction[] = [];
    const updated = accounts.map(acc => {
      if (acc.recordedBalance === undefined) return acc;
      const diff = Number((acc.recordedBalance - acc.balance).toFixed(2));
      if (diff !== 0) {
        newTxs.push({
          id: `adj-${Date.now()}-${Math.random()}`,
          accountId: acc.id,
          type: diff > 0 ? TransactionType.INCOME : TransactionType.EXPENSE,
          amount: Math.abs(diff),
          category: diff > 0 ? '余额同步' : '坏账/差额调整',
          date: new Date().toISOString().split('T')[0],
          note: '系统自动修正'
        });
      }
      const { recordedBalance, ...rest } = acc;
      return { ...rest, balance: recordedBalance };
    });
    setTransactions(prev => [...newTxs, ...prev]);
    setAccounts(updated);
  };

  const exportData = () => {
    const data: AppData = { accounts, transactions };
    const content = JSON.stringify(data, null, 2);
    const blob = new Blob([content], { type: 'application/json' });
    const a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = `moneyflow_backup_${new Date().toISOString().split('T')[0]}.json`;
    a.click();
  };

  const handleImport = (file: File) => {
    const reader = new FileReader();
    reader.onload = (e) => {
      try {
        const data = JSON.parse(e.target?.result as string);
        if (data && data.accounts) { 
          setAccounts(data.accounts || []); 
          setTransactions(data.transactions || []); 
          setIsDataLoaded(true);
          alert("数据恢复成功！");
        } else {
          throw new Error("文件格式不正确或已损坏");
        }
      } catch (err: any) { alert(`恢复失败: ${err.message}`); }
    };
    reader.readAsText(file);
  };

  const triggerManualSync = () => {
    const localData = getLocalBackup();
    if (localData) {
      setAccounts(localData.accounts);
      setTransactions(localData.transactions);
      localStorage.removeItem('MF_LOCAL_DATA');
      setIsDataLoaded(true);
      alert("同步成功！");
    } else {
      alert("没有发现本地备份记录。");
    }
  };

  if (mode === 'auth') {
    return <Auth onLogin={handleLogin} onSkipToLocal={startLocalMode} />;
  }

  return (
    <Layout 
      activeView={activeView} onViewChange={setActiveView}
      onExport={exportData} onLogout={handleLogout}
      username={mode === 'cloud' ? currentUser?.username || '用户' : '访客'}
    >
      <div className="mb-8 px-8 py-5 bg-white rounded-3xl shadow-[0_4px_20px_-4px_rgba(0,0,0,0.03)] border border-slate-100/60 flex items-center justify-between group">
        <div className="flex items-center gap-4 min-w-0">
          <div className="w-10 h-10 bg-blue-50 rounded-2xl flex items-center justify-center shrink-0">
            <svg className="w-5 h-5 text-blue-500" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2.5" d="M9.663 17h4.673M12 3v1m6.364 1.636l-.707.707M21 12h-1M4 12H3m3.343-5.657l-.707-.707m2.828 9.9a5 5 0 117.072 0l-.548.547A3.374 3.374 0 0014 18.469V19a2 2 0 11-4 0v-.531c0-.895-.356-1.754-.988-2.386l-.548-.547z" />
            </svg>
          </div>
          <p className="text-slate-700 font-bold text-sm truncate pr-4">“{aiInsight}”</p>
        </div>
        
        <div className="flex items-center gap-6 shrink-0 border-l border-slate-100 pl-6">
          <div className="flex flex-col items-end">
             <span className="text-[10px] font-black text-slate-400 uppercase tracking-widest leading-none mb-1">
               {mode === 'cloud' ? 'Secure Cloud' : 'Local Disk'}
             </span>
             <span className={`text-[11px] font-black ${isSaving ? 'text-blue-500' : 'text-slate-600'}`}>
               {isSaving ? '同步中...' : '已就绪'}
             </span>
          </div>
          <div className={`w-2.5 h-2.5 rounded-full ${
            dbStatus === 'connected' ? 'bg-emerald-500 shadow-[0_0_8px_rgba(16,185,129,0.3)]' : 
            dbStatus === 'error' ? 'bg-rose-500 shadow-[0_0_8px_rgba(244,63,94,0.3)]' : 'bg-amber-500 animate-pulse'
          }`}></div>
        </div>
      </div>

      {isDataLoaded && accounts.length === 0 && (
        <div className="mb-8 p-12 bg-white rounded-[3rem] border border-dashed border-slate-200 text-center flex flex-col items-center justify-center animate-in fade-in slide-in-from-bottom-4 duration-500">
          <div className="w-20 h-20 bg-slate-50 rounded-[2rem] flex items-center justify-center mb-6 text-slate-300">
            <svg className="w-10 h-10" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2.5" d="M20 13V6a2 2 0 00-2-2H6a2 2 0 00-2 2v7m16 0v5a2 2 0 01-2 2H6a2 2 0 01-2-2v-5m16 0h-2.586a1 1 0 00-.707.293l-2.414 2.414a1 1 0 01-.707.293h-3.172a1 1 0 01-.707-.293l-2.414-2.414A1 1 0 006.586 13H4" /></svg>
          </div>
          <h3 className="text-2xl font-black text-slate-800 mb-2 tracking-tight">欢迎使用 MoneyFlow</h3>
          <p className="text-slate-500 max-w-sm mb-10 text-sm leading-relaxed">您的账本目前空空如也。您可以开始创建第一个账户，或者从之前的备份中恢复数据。</p>
          
          <div className="flex flex-wrap justify-center gap-4">
            <button onClick={() => setActiveView('accounts')} className="px-8 py-3.5 bg-slate-900 text-white rounded-2xl font-bold shadow-xl shadow-slate-900/10 active:scale-95 transition-all">创建首个账户</button>
            <button onClick={triggerManualSync} className="px-8 py-3.5 bg-slate-100 text-slate-600 rounded-2xl font-bold hover:bg-slate-200 active:scale-95 transition-all">恢复浏览器记录</button>
            <button onClick={() => fileInputRef.current?.click()} className="px-8 py-3.5 bg-white border border-slate-200 text-slate-500 rounded-2xl font-bold hover:bg-slate-50 active:scale-95 transition-all">从备份文件恢复</button>
          </div>
          <input 
            type="file" 
            ref={fileInputRef} 
            onChange={e => e.target.files?.[0] && handleImport(e.target.files[0])} 
            accept=".json" 
            className="hidden" 
          />
        </div>
      )}

      {activeView === 'dashboard' && <Dashboard transactions={transactions} accounts={accounts} />}
      {activeView === 'accounts' && <AccountSection accounts={accounts} transactions={transactions} onAddAccount={addAccount} onUpdateAccount={updateAccount} onDeleteAccount={deleteAccount} onRecordBalance={recordBalance} onSettleAll={settleAll} />}
      {activeView === 'transactions' && <TransactionSection transactions={transactions} accounts={accounts} onAddTransaction={addTransaction} onUpdateTransaction={updateTransaction} onDeleteTransaction={deleteTransaction} />}
      {activeView === 'system_ledger' && <SystemLedger transactions={transactions} accounts={accounts} />}

      {confirmation.show && (
        <div className="fixed inset-0 bg-slate-950/60 backdrop-blur-sm z-[999] flex items-center justify-center p-4 animate-in fade-in duration-300">
          <div className="bg-white w-full max-w-sm rounded-[2.5rem] p-10 shadow-2xl animate-in zoom-in-95 duration-200 border border-slate-100">
            <div className="w-16 h-16 bg-blue-50 text-blue-600 rounded-2xl flex items-center justify-center mb-6">
              <svg className="w-8 h-8" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2.5" d="M7 16a4 4 0 01-.88-7.903A5 5 0 1115.9 6L16 6a5 5 0 011 9.9M9 19l3 3m0 0l3-3m-3 3V10" /></svg>
            </div>
            <h3 className="text-xl font-black text-slate-800 mb-2 tracking-tight">{confirmation.title}</h3>
            <p className="text-slate-500 text-sm mb-10 leading-relaxed font-medium">{confirmation.message}</p>
            <div className="flex flex-col gap-3">
              <button onClick={confirmation.onConfirm} className="w-full py-4 text-white rounded-2xl font-bold bg-blue-600 shadow-lg shadow-blue-500/20 active:scale-95 transition-all">立即同步</button>
              <button onClick={() => setConfirmation(prev => ({ ...prev, show: false }))} className="w-full py-4 bg-slate-50 text-slate-400 rounded-2xl font-bold hover:bg-slate-100 transition-colors">暂不处理</button>
            </div>
          </div>
        </div>
      )}
    </Layout>
  );
};

export default App;
