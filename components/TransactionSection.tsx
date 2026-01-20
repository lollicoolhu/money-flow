
import React, { useState, useEffect, useMemo } from 'react';
import { Transaction, TransactionType, Account } from '../types';
import { CATEGORIES } from '../constants';

interface TransactionSectionProps {
  transactions: Transaction[];
  accounts: Account[];
  onAddTransaction: (tx: Omit<Transaction, 'id'>) => void;
  onUpdateTransaction: (txId: string, tx: Omit<Transaction, 'id'>) => void;
  onDeleteTransaction: (txId: string) => void;
}

const TransactionSection: React.FC<TransactionSectionProps> = ({ transactions, accounts, onAddTransaction, onUpdateTransaction, onDeleteTransaction }) => {
  const [isAdding, setIsAdding] = useState(false);
  const [editingTxId, setEditingTxId] = useState<string | null>(null);
  const [txType, setTxType] = useState<TransactionType>(TransactionType.EXPENSE);
  const [formData, setFormData] = useState({
    accountId: '',
    toAccountId: '',
    amount: 0,
    category: CATEGORIES.EXPENSE[0],
    date: new Date().toISOString().split('T')[0],
    note: ''
  });

  // 处理编辑状态回填
  useEffect(() => {
    if (editingTxId) {
      const tx = transactions.find(t => t.id === editingTxId);
      if (tx) {
        setTxType(tx.type);
        setFormData({
          accountId: tx.accountId,
          toAccountId: tx.toAccountId || '',
          amount: tx.amount,
          category: tx.category,
          date: tx.date,
          note: tx.note
        });
        setIsAdding(true);
      }
    } else {
      setFormData({
        accountId: accounts[0]?.id || '',
        toAccountId: '',
        amount: 0,
        category: CATEGORIES.EXPENSE[0],
        date: new Date().toISOString().split('T')[0],
        note: ''
      });
      setTxType(TransactionType.EXPENSE);
    }
  }, [editingTxId, transactions, accounts]);

  const transactionsWithSnapshots = useMemo(() => {
    const accountBalances = new Map<string, number>();
    accounts.forEach(acc => accountBalances.set(acc.id, acc.balance));

    const sorted = [...transactions].sort((a, b) => {
      const dateDiff = new Date(b.date).getTime() - new Date(a.date).getTime();
      if (dateDiff !== 0) return dateDiff;
      return b.id.localeCompare(a.id);
    });

    const snapshots = new Map<string, { 
      beforeFrom: number, 
      afterFrom: number, 
      beforeTo?: number, 
      afterTo?: number 
    }>();

    for (const tx of sorted) {
      const afterFrom = accountBalances.get(tx.accountId) || 0;
      const afterTo = tx.toAccountId ? (accountBalances.get(tx.toAccountId) || 0) : undefined;
      let beforeFrom = afterFrom;
      let beforeTo = afterTo;

      if (tx.type === TransactionType.INCOME) beforeFrom = Number((afterFrom - tx.amount).toFixed(2));
      else if (tx.type === TransactionType.EXPENSE) beforeFrom = Number((afterFrom + tx.amount).toFixed(2));
      else if (tx.type === TransactionType.TRANSFER && tx.toAccountId) {
        beforeFrom = Number((afterFrom + tx.amount).toFixed(2));
        beforeTo = Number((afterTo! - tx.amount).toFixed(2));
      }
      snapshots.set(tx.id, { beforeFrom, afterFrom, beforeTo, afterTo });
      accountBalances.set(tx.accountId, beforeFrom);
      if (tx.toAccountId) accountBalances.set(tx.toAccountId, beforeTo!);
    }
    return sorted.map(tx => ({ ...tx, snapshot: snapshots.get(tx.id) }));
  }, [transactions, accounts]);

  useEffect(() => {
    if (isAdding && !editingTxId && accounts.length > 0) {
      if (!formData.accountId || !accounts.find(a => a.id === formData.accountId)) {
        setFormData(prev => ({ ...prev, accountId: accounts[0].id }));
      }
    }
  }, [isAdding, editingTxId, accounts]);

  useEffect(() => {
    // 仅在手动切换类型时切换分类，避免编辑回填时被覆盖
    if (!editingTxId) {
      if (txType === TransactionType.INCOME) setFormData(prev => ({ ...prev, category: CATEGORIES.INCOME[0] }));
      else if (txType === TransactionType.EXPENSE) setFormData(prev => ({ ...prev, category: CATEGORIES.EXPENSE[0] }));
      else if (txType === TransactionType.TRANSFER) setFormData(prev => ({ ...prev, category: '内部转账' }));
    }
  }, [txType, editingTxId]);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!formData.accountId) return;
    if (txType === TransactionType.TRANSFER && (!formData.toAccountId || formData.accountId === formData.toAccountId)) {
        alert("请选择有效的目标账户");
        return;
    }
    if (formData.amount <= 0) return;

    const finalData = {
      ...formData,
      type: txType,
      category: txType === TransactionType.TRANSFER ? '内部转账' : formData.category
    };

    if (editingTxId) {
      onUpdateTransaction(editingTxId, finalData);
    } else {
      onAddTransaction(finalData);
    }
    
    setIsAdding(false);
    setEditingTxId(null);
  };

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <h2 className="text-xl font-bold text-slate-800">交易流水</h2>
        <button 
          onClick={() => { setEditingTxId(null); setIsAdding(true); }}
          className="px-6 py-2.5 bg-slate-800 text-white rounded-xl font-medium hover:bg-slate-700 transition-all shadow-md active:scale-95 disabled:opacity-50 disabled:cursor-not-allowed"
          disabled={accounts.length === 0}
        >
          {accounts.length === 0 ? '请先创建账户' : '记一笔'}
        </button>
      </div>

      <div className="bg-white rounded-2xl shadow-sm border border-slate-100 overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left">
            <thead className="bg-slate-50 border-b border-slate-100">
              <tr>
                <th className="px-6 py-4 text-xs font-semibold text-slate-500 uppercase tracking-wider">日期</th>
                <th className="px-6 py-4 text-xs font-semibold text-slate-500 uppercase tracking-wider">详情</th>
                <th className="px-6 py-4 text-xs font-semibold text-slate-500 uppercase tracking-wider text-right">金额及余额变化</th>
                <th className="px-6 py-4 text-xs font-semibold text-slate-500 uppercase tracking-wider text-center">操作</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-50">
              {transactionsWithSnapshots.length > 0 ? (
                transactionsWithSnapshots.map(tx => {
                  const acc = accounts.find(a => a.id === tx.accountId);
                  const toAcc = tx.toAccountId ? accounts.find(a => a.id === tx.toAccountId) : null;
                  const snap = tx.snapshot;
                  
                  return (
                    <tr key={tx.id} className="hover:bg-slate-50/50 transition-colors group">
                      <td className="px-6 py-4 text-sm text-slate-600 whitespace-nowrap">{tx.date}</td>
                      <td className="px-6 py-4">
                        <div className="flex flex-col gap-1">
                          <div className="flex items-center gap-2">
                            <div className="w-2 h-2 rounded-full shrink-0" style={{backgroundColor: acc?.color || '#cbd5e1'}}></div>
                            <span className="text-sm font-medium text-slate-700">{acc?.name || '未知'}</span>
                            {tx.type === TransactionType.TRANSFER && (
                               <>
                                 <svg className="w-3 h-3 text-slate-400" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                   <path strokeLinecap="round" strokeLinejoin="round" strokeWidth="3" d="M13 7l5 5m0 0l-5 5m5-5H6" />
                                 </svg>
                                 <span className="text-sm font-medium text-slate-700">{toAcc?.name || '未知'}</span>
                               </>
                            )}
                          </div>
                          <div className="flex items-center gap-2">
                            <span className={`text-[11px] px-1.5 py-0.5 rounded font-bold ${
                              tx.type === TransactionType.INCOME ? 'bg-emerald-50 text-emerald-600' : 
                              tx.type === TransactionType.EXPENSE ? 'bg-rose-50 text-rose-600' : 'bg-slate-100 text-slate-500'
                            }`}>
                              {tx.category}
                            </span>
                            <span className="text-xs text-slate-400 truncate max-w-[150px]">{tx.note}</span>
                          </div>
                        </div>
                      </td>
                      <td className="px-6 py-4 text-right whitespace-nowrap">
                        <div className="flex flex-col items-end">
                          <span className={`text-base font-bold ${
                            tx.type === TransactionType.INCOME ? 'text-emerald-600' : 
                            tx.type === TransactionType.EXPENSE ? 'text-rose-600' : 'text-slate-500'
                          }`}>
                            {tx.type === TransactionType.INCOME ? '+' : tx.type === TransactionType.EXPENSE ? '-' : ''}
                            ¥{tx.amount.toLocaleString(undefined, { minimumFractionDigits: 2 })}
                          </span>
                          <div className="flex flex-col items-end mt-0.5">
                            <span className="text-[10px] text-slate-400 font-medium font-mono">
                              {snap?.beforeFrom.toLocaleString()} → {snap?.afterFrom.toLocaleString()}
                            </span>
                          </div>
                        </div>
                      </td>
                      <td className="px-6 py-4 text-center">
                        <div className="flex items-center justify-center gap-1 opacity-0 group-hover:opacity-100 transition-opacity">
                          <button 
                            onClick={() => setEditingTxId(tx.id)}
                            className="p-2 text-slate-300 hover:text-emerald-500 hover:bg-emerald-50 rounded-lg"
                            title="编辑记录"
                          >
                            <svg className="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2.5" d="M11 5H6a2 2 0 00-2 2v11a2 2 0 002 2h11a2 2 0 002-2v-5m-1.414-9.414a2 2 0 112.828 2.828L11.828 15H9v-2.828l8.586-8.586z" />
                            </svg>
                          </button>
                          <button 
                            onClick={() => { if(window.confirm('确定要删除这笔记录吗？')) onDeleteTransaction(tx.id); }}
                            className="p-2 text-slate-300 hover:text-rose-500 hover:bg-rose-50 rounded-lg"
                            title="删除交易"
                          >
                            <svg className="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2.5" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-4v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16" />
                            </svg>
                          </button>
                        </div>
                      </td>
                    </tr>
                  );
                })
              ) : (
                <tr>
                  <td colSpan={4} className="px-6 py-10 text-center text-slate-400 text-sm italic font-medium">暂无交易记录</td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>

      {isAdding && (
        <div className="fixed inset-0 bg-slate-900/60 backdrop-blur-sm z-50 flex items-center justify-center p-4">
          <div className="bg-white w-full max-w-lg rounded-3xl p-8 shadow-2xl animate-in fade-in zoom-in-95 duration-200 overflow-y-auto max-h-[90vh]">
            <div className="flex items-center justify-between mb-8">
              <h3 className="text-2xl font-bold text-slate-800">{editingTxId ? '编辑记录' : '新增记录'}</h3>
              <div className="flex bg-slate-100 p-1 rounded-xl">
                {[
                  { id: TransactionType.EXPENSE, label: '支出' },
                  { id: TransactionType.INCOME, label: '收入' },
                  { id: TransactionType.TRANSFER, label: '转账' }
                ].map(tab => (
                  <button
                    key={tab.id}
                    type="button"
                    onClick={() => setTxType(tab.id)}
                    className={`px-4 py-1.5 rounded-lg text-sm font-semibold transition-all ${
                      txType === tab.id ? 'bg-white text-slate-800 shadow-sm' : 'text-slate-500 hover:text-slate-700'
                    }`}
                  >
                    {tab.label}
                  </button>
                ))}
              </div>
            </div>

            <form onSubmit={handleSubmit} className="space-y-6">
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                <div>
                  <label className="block text-xs font-bold text-slate-400 mb-2 uppercase tracking-widest">
                    {txType === TransactionType.TRANSFER ? '转出账户' : '记账账户'}
                  </label>
                  <select 
                    required
                    value={formData.accountId}
                    onChange={e => setFormData({...formData, accountId: e.target.value})}
                    className="w-full px-4 py-3 bg-slate-50 border border-slate-100 rounded-xl outline-none focus:ring-2 focus:ring-blue-500 font-medium text-slate-900"
                  >
                    {accounts.map(a => <option key={a.id} value={a.id}>{a.name} (当前: ¥{a.balance.toLocaleString()})</option>)}
                  </select>
                </div>
                {txType === TransactionType.TRANSFER && (
                  <div>
                    <label className="block text-xs font-bold text-slate-400 mb-2 uppercase tracking-widest">转入账户</label>
                    <select 
                      required
                      value={formData.toAccountId}
                      onChange={e => setFormData({...formData, toAccountId: e.target.value})}
                      className="w-full px-4 py-3 bg-slate-50 border border-slate-100 rounded-xl outline-none focus:ring-2 focus:ring-blue-500 font-medium text-slate-900"
                    >
                      <option value="" disabled>选择目标账户</option>
                      {accounts.filter(a => a.id !== formData.accountId).map(a => <option key={a.id} value={a.id}>{a.name}</option>)}
                    </select>
                  </div>
                )}
                <div className={txType === TransactionType.TRANSFER ? 'sm:col-span-2' : ''}>
                  <label className="block text-xs font-bold text-slate-400 mb-2 uppercase tracking-widest">日期</label>
                  <input 
                    type="date"
                    value={formData.date}
                    onChange={e => setFormData({...formData, date: e.target.value})}
                    className="w-full px-4 py-3 bg-slate-50 border border-slate-100 rounded-xl outline-none focus:ring-2 focus:ring-blue-500 text-slate-900 font-medium"
                  />
                </div>
              </div>

              <div>
                <label className="block text-xs font-bold text-slate-400 mb-2 uppercase tracking-widest">金额</label>
                <div className="relative">
                  <span className="absolute left-4 top-1/2 -translate-y-1/2 text-2xl font-bold text-slate-300">¥</span>
                  <input 
                    required
                    type="number"
                    step="0.01"
                    min="0.01"
                    value={formData.amount || ''}
                    onChange={e => setFormData({...formData, amount: parseFloat(e.target.value) || 0})}
                    className={`w-full pl-10 pr-4 py-4 bg-slate-50 border border-slate-100 rounded-2xl outline-none focus:ring-2 text-3xl font-bold ${
                      txType === TransactionType.INCOME ? 'text-emerald-600 focus:ring-emerald-500' : 
                      txType === TransactionType.EXPENSE ? 'text-rose-600 focus:ring-rose-500' : 'text-slate-900 focus:ring-slate-400'
                    }`}
                    placeholder="0.00"
                  />
                </div>
              </div>

              {txType !== TransactionType.TRANSFER && (
                <div>
                  <label className="block text-xs font-bold text-slate-400 mb-2 uppercase tracking-widest">分类</label>
                  <div className="flex gap-2 flex-wrap max-h-40 overflow-y-auto p-1">
                    {(txType === TransactionType.INCOME ? CATEGORIES.INCOME : CATEGORIES.EXPENSE).map(cat => (
                      <button
                        key={cat}
                        type="button"
                        onClick={() => setFormData({...formData, category: cat})}
                        className={`px-4 py-2 rounded-xl text-sm font-semibold transition-all ${
                          formData.category === cat ? 'bg-slate-800 text-white shadow-md' : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
                        }`}
                      >
                        {cat}
                      </button>
                    ))}
                  </div>
                </div>
              )}

              <div>
                <label className="block text-xs font-bold text-slate-400 mb-2 uppercase tracking-widest">备注 (可选)</label>
                <input 
                  type="text"
                  value={formData.note}
                  onChange={e => setFormData({...formData, note: e.target.value})}
                  className="w-full px-4 py-3 bg-slate-50 border border-slate-100 rounded-xl outline-none focus:ring-2 focus:ring-blue-500 text-slate-900 font-medium"
                  placeholder="添加备注..."
                />
              </div>

              <div className="flex gap-4 pt-4">
                <button 
                  type="button" 
                  onClick={() => { setIsAdding(false); setEditingTxId(null); }}
                  className="flex-1 px-4 py-3 border border-slate-200 rounded-xl font-bold text-slate-600 hover:bg-slate-50 transition-colors"
                >
                  取消
                </button>
                <button 
                  type="submit"
                  className={`flex-1 px-4 py-3 text-white rounded-xl font-bold shadow-xl transition-all hover:-translate-y-0.5 active:scale-95 ${
                    txType === TransactionType.INCOME ? 'bg-emerald-600 shadow-emerald-500/20' : 
                    txType === TransactionType.EXPENSE ? 'bg-rose-600 shadow-rose-500/20' : 'bg-slate-700 shadow-slate-500/20'
                  }`}
                >
                  {editingTxId ? '更新记录' : '保存记录'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};

export default TransactionSection;
