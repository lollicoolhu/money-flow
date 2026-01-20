
import { GoogleGenAI } from "@google/genai";
import { Transaction, Account } from "../types";

export const getFinancialInsights = async (transactions: Transaction[], accounts: Account[]): Promise<string> => {
  // Always use process.env.API_KEY directly for initialization
  const ai = new GoogleGenAI({ apiKey: process.env.API_KEY });
  
  const context = `
    User's accounts: ${JSON.stringify(accounts.map(a => ({ name: a.name, balance: a.balance })))}
    Recent transactions: ${JSON.stringify(transactions.slice(-10).map(t => ({ type: t.type, amount: t.amount, category: t.category, date: t.date })))}
  `;

  try {
    const response = await ai.models.generateContent({
      model: 'gemini-3-flash-preview',
      contents: `基于以下财务数据，提供简短的财务建议（50字以内）：${context}`,
    });
    // Use .text property to get response string
    return response.text || "保持良好的记账习惯，祝你财富稳步增长。";
  } catch (error) {
    console.error("AI Insights Error:", error);
    return "无法获取AI建议，请检查网络连接。";
  }
};
