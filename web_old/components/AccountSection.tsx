
import React, { useState, useEffect } from 'react';
import { Account, Transaction, TransactionType } from '../types';
import { ACCOUNT_TYPES, COLORS } from '../constants';

interface AccountSectionProps {
  accounts: Account[];
  transactions: Transaction[];
  onAddAccount: (account: Omit<Account, 'id'>) => void;
  onUpdateAccount: (id: string, fields: Partial<Account>) => void;
  onDeleteAccount: (accountId: string) => void;
  onRecordBalance: (accountId: string, newBalance: number) => void;
  onSettleAll: () => void;
}

const AccountSection: React.FC<AccountSectionProps> = ({ accounts, transactions, onAddAccount, onUpdateAccount, onDeleteAccount, onRecordBalance, onSettleAll }) => {
  const [isAdding, setIsAdding] = useState(false);
  const [editingAccId, setEditingAccId] = useState<string | null>(null);
  const [recordingAcc, setRecordingAcc] = useState<Account | null>(null);
  const [recordValue, setRecordValue] = useState<number>(0);
  
  const [newAcc, setNewAcc] = useState({ name: '', type: ACCOUNT_TYPES[0], balance: 0, color: COLORS[0] });

  useEffect(() => {
    if (editingAccId) {
      const acc = accounts.find(a => a.id === editingAccId);
      if (acc) {
        setNewAcc({
          name: acc.name,
          type: acc.type,
          balance: acc.balance,
          color: acc.color
        });
        setIsAdding(true);
      }
    } else {
      setNewAcc({ name: '', type: ACCOUNT_TYPES[0], balance: 0, color: COLORS[0] });
    }
  }, [editingAccId]);

  const handleRecordSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (recordingAcc) {
      onRecordBalance(recordingAcc.id, recordValue);
      setRecordingAcc(null);
    }
  };

  const calculateBadDebt = (accountId: string) => {
    return transactions
      .filter(tx => tx.accountId === accountId && tx.category === '坏账/差额调整')
      .reduce((sum, tx) => sum + tx.amount, 0);
  };

  const calculateSyncGain = (accountId: string) => {
    return transactions
      .filter(tx => tx.accountId === accountId && tx.category === '余额同步')
      .reduce((sum, tx) => sum + tx.amount, 0);
  };

  const pendingCount = accounts.filter(a => a.recordedBalance !== undefined).length;

  return (
    <div className="space-y-6">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <h2 className="text-xl font-bold text-slate-800">资产账户</h2>
        <div className="flex gap-2">
          {pendingCount > 0 && (
            <button 
              onClick={onSettleAll}
              className="px-4 py-2 bg-rose-500 text-white rounded-lg text-sm font-bold hover:bg-rose-600 transition-colors shadow-lg shadow-rose-200 animate-pulse"
            >
              月末结算 ({pendingCount})
            </button>
          )}
          <button 
            onClick={() => { setEditingAccId(null); setIsAdding(true); }}
            className="px-4 py-2 bg-blue-600 text-white rounded-lg text-sm font-medium hover:bg-blue-700 transition-colors shadow-sm"
          >
            + 新建账户
          </button>
        </div>
      </div>

      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
        {accounts.map(acc => {
          const isPending = acc.recordedBalance !== undefined;
          const badDebt = calculateBadDebt(acc.id);
          const syncGain = calculateSyncGain(acc.id);
          const diff = isPending ? (acc.recordedBalance! - acc.balance) : 0;
          
          return (
            <div key={acc.id} className={`bg-white p-4 rounded-2xl border ${isPending ? 'border-amber-200 bg-amber-50/20' : 'border-slate-100'} shadow-sm relative overflow-hidden group hover:shadow-md transition-all flex flex-col justify-between min-h-[140px]`}>
              <div className="absolute top-0 left-0 w-1.5 h-full" style={{ backgroundColor: acc.color }}></div>
              
              <div>
                <div className="flex items-start justify-between mb-1">
                  <div className="min-w-0">
                    <p className="text-[10px] text-slate-400 font-bold uppercase truncate">{acc.type}</p>
                    <h3 className="font-bold text-slate-800 flex items-center gap-1.5 truncate">
                      {acc.name}
                      {isPending && <span className="w-1.5 h-1.5 rounded-full bg-amber-500 shrink-0"></span>}
                    </h3>
                  </div>
                  <div className="flex shrink-0">
                    <button onClick={() => { setRecordingAcc(acc); setRecordValue(acc.recordedBalance ?? acc.balance); }} className="p-1.5 text-slate-300 hover:text-blue-500 hover:bg-blue-50 rounded-lg transition-colors opacity-0 group-hover:opacity-100" title="校对实际余额">
                      <svg className="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2.5" d="M9 7h6m0 10v-3m-3 3h.01M9 17h.01M9 14h.01M12 14h.01M15 11h.01M12 11h.01M9 11h.01M7 21h10a2 2 0 002-2V5a2 2 0 00-2-2H7a2 2 0 00-2 2v14a2 2 0 002 2z" /></svg>
                    </button>
                    <button onClick={() => setEditingAccId(acc.id)} className="p-1.5 text-slate-300 hover:text-emerald-500 hover:bg-emerald-50 rounded-lg transition-colors opacity-0 group-hover:opacity-100" title="编辑账户信息">
                      <svg className="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2.5" d="M11 5H6a2 2 0 00-2 2v11a2 2 0 002 2h11a2 2 0 002-2v-5m-1.414-9.414a2 2 0 112.828 2.828L11.828 15H9v-2.828l8.586-8.586z" /></svg>
                    </button>
                    <button onClick={() => onDeleteAccount(acc.id)} className="p-1.5 text-slate-300 hover:text-rose-500 hover:bg-rose-50 rounded-lg transition-colors opacity-0 group-hover:opacity-100" title="删除账户">
                      <svg className="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2.5" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-4v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16" /></svg>
                    </button>
                  </div>
                </div>
                
                <div className="flex items-baseline gap-2">
                  <p className="text-xl font-black text-slate-900">¥{acc.balance.toLocaleString(undefined, { minimumFractionDigits: 2 })}</p>
                  <div className="flex gap-1">
                    {badDebt > 0 && <span className="text-[9px] font-bold text-rose-500 bg-rose-50 px-1 rounded border border-rose-100">-¥{badDebt.toLocaleString()}</span>}
                    {syncGain > 0 && <span className="text-[9px] font-bold text-emerald-500 bg-emerald-50 px-1 rounded border border-emerald-100">+¥{syncGain.toLocaleString()}</span>}
                  </div>
                </div>
              </div>

              {isPending && (
                <div className="mt-3 pt-2 border-t border-amber-100/60">
                  <div className="grid grid-cols-2 gap-2">
                    <div className="bg-white/60 p-1.5 rounded-lg border border-amber-100">
                      <p className="text-[9px] text-amber-600 font-bold uppercase mb-0.5">记录余额</p>
                      <p className="text-xs font-bold text-slate-700">¥{acc.recordedBalance?.toLocaleString(undefined, { minimumFractionDigits: 1 })}</p>
                    </div>
                    <div className="bg-white/60 p-1.5 rounded-lg border border-amber-100">
                      <p className="text-[9px] text-slate-400 font-bold uppercase mb-0.5">预期差额</p>
                      <p className={`text-xs font-black ${diff < 0 ? 'text-rose-500' : diff > 0 ? 'text-emerald-500' : 'text-slate-400'}`}>
                        {diff > 0 ? '+' : ''}{diff.toLocaleString(undefined, { minimumFractionDigits: 1 })}
                      </p>
                    </div>
                  </div>
                </div>
              )}
            </div>
          );
        })}
      </div>

      {/* Record Balance Modal */}
      {recordingAcc && (
        <div className="fixed inset-0 bg-slate-900/40 backdrop-blur-sm z-50 flex items-center justify-center p-4">
          <div className="bg-white w-full max-md rounded-2xl p-6 shadow-2xl animate-in zoom-in-95 duration-200">
            <h3 className="text-lg font-bold text-slate-800 mb-2">记录实际余额</h3>
            <p className="text-sm text-slate-500 mb-6">输入该账户当前的实际持有金额，差额将在月末结算时自动平摊为坏账或收益。</p>
            <form onSubmit={handleRecordSubmit} className="space-y-4">
              <div>
                <label className="block text-sm font-medium text-slate-600 mb-1">账户: {recordingAcc.name}</label>
                <div className="text-xs text-slate-400 mb-2">账面余额: ¥{recordingAcc.balance.toLocaleString()}</div>
                <input required autoFocus type="number" step="0.01" value={recordValue} onChange={e => setRecordValue(parseFloat(e.target.value) || 0)} className="w-full px-4 py-3 bg-slate-50 border border-slate-200 rounded-xl text-xl font-bold text-slate-800 focus:ring-2 focus:ring-blue-500 outline-none" />
              </div>
              <div className="bg-amber-50 p-3 rounded-xl text-xs text-amber-800 border border-amber-100 flex justify-between font-bold">
                <span>预期结算差额:</span>
                <span className={recordValue - recordingAcc.balance < 0 ? 'text-rose-600' : 'text-emerald-600'}>¥{(recordValue - recordingAcc.balance).toLocaleString()}</span>
              </div>
              <div className="flex gap-3 pt-2">
                <button type="button" onClick={() => setRecordingAcc(null)} className="flex-1 px-4 py-2 border border-slate-200 rounded-lg font-medium text-slate-600">取消</button>
                <button type="submit" className="flex-1 px-4 py-2 bg-blue-600 text-white rounded-lg font-medium hover:bg-blue-700 shadow-lg">保存</button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Add/Edit Account Modal */}
      {isAdding && (
        <div className="fixed inset-0 bg-slate-900/40 backdrop-blur-sm z-50 flex items-center justify-center p-4">
          <div className="bg-white w-full max-w-md rounded-2xl p-6 shadow-2xl animate-in zoom-in-95 duration-200">
            <h3 className="text-lg font-bold text-slate-800 mb-4">{editingAccId ? '编辑账户' : '创建新账户'}</h3>
            <form onSubmit={(e) => { 
              e.preventDefault(); 
              if (editingAccId) {
                onUpdateAccount(editingAccId, { name: newAcc.name, type: newAcc.type, color: newAcc.color });
              } else {
                onAddAccount(newAcc); 
              }
              setIsAdding(false);
              setEditingAccId(null);
            }} className="space-y-4">
              <div>
                <label className="block text-sm font-medium text-slate-600 mb-1">名称</label>
                <input required type="text" value={newAcc.name} onChange={e => setNewAcc({...newAcc, name: e.target.value})} className="w-full px-4 py-2 border border-slate-200 rounded-lg focus:ring-2 focus:ring-blue-500 outline-none" placeholder="如：工资卡" />
              </div>
              <div className="grid grid-cols-2 gap-4">
                <div>
                  <label className="block text-sm font-medium text-slate-600 mb-1">类型</label>
                  <select value={newAcc.type} onChange={e => setNewAcc({...newAcc, type: e.target.value})} className="w-full px-4 py-2 border border-slate-200 rounded-lg outline-none">
                    {ACCOUNT_TYPES.map(t => <option key={t} value={t}>{t}</option>)}
                  </select>
                </div>
                <div>
                  <label className="block text-sm font-medium text-slate-600 mb-1">当前余额</label>
                  <input 
                    type="number" 
                    value={newAcc.balance} 
                    onChange={e => setNewAcc({...newAcc, balance: parseFloat(e.target.value) || 0})} 
                    className={`w-full px-4 py-2 border border-slate-200 rounded-lg outline-none ${editingAccId ? 'bg-slate-50 text-slate-400 cursor-not-allowed' : ''}`}
                    disabled={!!editingAccId}
                  />
                  {editingAccId && <p className="text-[10px] text-slate-400 mt-1">余额只能通过流水变动修改</p>}
                </div>
              </div>
              <div>
                <label className="block text-sm font-medium text-slate-600 mb-1">颜色</label>
                <div className="flex gap-2 flex-wrap">
                  {COLORS.map(c => <button key={c} type="button" onClick={() => setNewAcc({...newAcc, color: c})} className={`w-6 h-6 rounded-full border-2 ${newAcc.color === c ? 'border-slate-800 scale-110' : 'border-transparent'}`} style={{ backgroundColor: c }} />)}
                </div>
              </div>
              <div className="flex gap-3 pt-4">
                <button type="button" onClick={() => { setIsAdding(false); setEditingAccId(null); }} className="flex-1 px-4 py-2 border border-slate-200 rounded-lg font-medium text-slate-600">取消</button>
                <button type="submit" className="flex-1 px-4 py-2 bg-blue-600 text-white rounded-lg font-medium shadow-lg">{editingAccId ? '更新账户' : '创建'}</button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};

export default AccountSection;
