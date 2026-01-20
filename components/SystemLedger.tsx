
import React, { useMemo } from 'react';
import { Transaction, Account, TransactionType } from '../types';

interface SystemLedgerProps {
  transactions: Transaction[];
  accounts: Account[];
}

const SystemLedger: React.FC<SystemLedgerProps> = ({ transactions, accounts }) => {
  const adjustments = useMemo(() => {
    return transactions.filter(t => 
      t.category === '坏账/差额调整' || t.category === '余额同步'
    ).sort((a, b) => new Date(b.date).getTime() - new Date(a.date).getTime());
  }, [transactions]);

  const stats = useMemo(() => {
    let badDebtTotal = 0;
    let syncGainTotal = 0;
    adjustments.forEach(t => {
      if (t.category === '坏账/差额调整') badDebtTotal += t.amount;
      if (t.category === '余额同步') syncGainTotal += t.amount;
    });
    return { badDebtTotal, syncGainTotal };
  }, [adjustments]);

  return (
    <div className="space-y-6 animate-in fade-in duration-500">
      <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
        <div className="bg-rose-50 border border-rose-100 p-4 rounded-2xl">
          <p className="text-xs font-bold text-rose-500 uppercase tracking-wider mb-1">历史累计坏账 (净损失)</p>
          <p className="text-2xl font-black text-rose-700">¥{stats.badDebtTotal.toLocaleString()}</p>
        </div>
        <div className="bg-emerald-50 border border-emerald-100 p-4 rounded-2xl">
          <p className="text-xs font-bold text-emerald-500 uppercase tracking-wider mb-1">历史累计同步收益</p>
          <p className="text-2xl font-black text-emerald-700">¥{stats.syncGainTotal.toLocaleString()}</p>
        </div>
      </div>

      <div className="bg-white rounded-2xl shadow-sm border border-slate-100 overflow-hidden">
        <div className="px-6 py-4 border-b border-slate-50 bg-slate-50/50 flex items-center justify-between">
          <h3 className="font-bold text-slate-800">系统调账追溯流水</h3>
          <span className="text-[10px] bg-slate-200 text-slate-500 px-2 py-1 rounded-full font-bold">审计记录</span>
        </div>
        
        <div className="overflow-x-auto">
          <table className="w-full text-left">
            <thead className="bg-slate-50/30 border-b border-slate-100">
              <tr>
                <th className="px-6 py-4 text-[10px] font-bold text-slate-400 uppercase">核算日期</th>
                <th className="px-6 py-4 text-[10px] font-bold text-slate-400 uppercase">账户与事由</th>
                <th className="px-6 py-4 text-[10px] font-bold text-slate-400 uppercase text-right">修正路径 (Δ)</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-50">
              {adjustments.length > 0 ? (
                adjustments.map(t => {
                  const acc = accounts.find(a => a.id === t.accountId);
                  const isLoss = t.category === '坏账/差额调整';
                  
                  return (
                    <tr key={t.id} className="hover:bg-slate-50/50 transition-colors">
                      <td className="px-6 py-4 text-sm text-slate-500 font-medium">{t.date}</td>
                      <td className="px-6 py-4">
                        <div className="flex items-center gap-2 mb-1">
                          <div className="w-1.5 h-1.5 rounded-full" style={{backgroundColor: acc?.color}}></div>
                          <span className="text-sm font-bold text-slate-800">{acc?.name}</span>
                        </div>
                        <div className="flex items-center gap-2">
                          <span className={`text-[10px] px-1.5 py-0.5 rounded font-bold ${isLoss ? 'bg-rose-100 text-rose-600' : 'bg-emerald-100 text-emerald-600'}`}>
                            {t.category}
                          </span>
                          <span className="text-xs text-slate-400 italic truncate max-w-[200px]">{t.note}</span>
                        </div>
                      </td>
                      <td className="px-6 py-4 text-right">
                        <div className="flex flex-col items-end">
                          <span className={`text-sm font-black ${isLoss ? 'text-rose-600' : 'text-emerald-600'}`}>
                            {isLoss ? '-' : '+'} ¥{t.amount.toLocaleString(undefined, { minimumFractionDigits: 2 })}
                          </span>
                          <div className="flex items-center gap-1 text-[10px] text-slate-400 font-mono mt-0.5">
                            <svg className="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2" d="M9 5l7 7-7 7"/></svg>
                            <span>调账已存入系统账本</span>
                          </div>
                        </div>
                      </td>
                    </tr>
                  );
                })
              ) : (
                <tr>
                  <td colSpan={3} className="px-6 py-12 text-center">
                    <div className="flex flex-col items-center gap-2 opacity-30">
                      <svg className="w-10 h-10" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2" d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z"/></svg>
                      <p className="text-sm font-medium">尚无调账记录，您的账面非常精准</p>
                    </div>
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
};

export default SystemLedger;
