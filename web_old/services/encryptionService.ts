
import CryptoJS from 'crypto-js';

/**
 * 核心加密服务：使用 CryptoJS 实现，不依赖浏览器原生的 SubtleCrypto API。
 * 解决了在非 HTTPS 环境下 window.crypto.subtle 为 undefined 的问题。
 */
export const EncryptionService = {
  
  /**
   * 始终返回 true，因为我们现在使用的是纯 JS 实现的 CryptoJS
   */
  isSupported(): boolean {
    return true;
  },

  /**
   * 生成随机盐
   */
  generateSalt(): string {
    return CryptoJS.lib.WordArray.random(16).toString(CryptoJS.enc.Base64);
  },

  /**
   * 派生密钥：使用 PBKDF2 算法
   * @returns 返回密钥的 Hex 字符串，供后续加密使用
   */
  async deriveKey(password: string, saltStr: string): Promise<string> {
    const iterations = 1000;
    const keySize = 256 / 32;
    const salt = CryptoJS.enc.Base64.parse(saltStr);
    
    const key = CryptoJS.PBKDF2(password, salt, {
      keySize: keySize,
      iterations: iterations,
      hasher: CryptoJS.algo.SHA256
    });
    
    return key.toString();
  },

  /**
   * 加密数据
   */
  async encrypt(data: any, keyHex: string): Promise<{ iv: string; data: string }> {
    const jsonString = JSON.stringify(data);
    const iv = CryptoJS.lib.WordArray.random(128 / 8);
    
    const encrypted = CryptoJS.AES.encrypt(jsonString, CryptoJS.enc.Hex.parse(keyHex), {
      iv: iv,
      mode: CryptoJS.mode.CBC,
      padding: CryptoJS.pad.Pkcs7
    });

    return {
      iv: iv.toString(CryptoJS.enc.Base64),
      data: encrypted.toString()
    };
  },

  /**
   * 解密数据
   */
  async decrypt(encrypted: { iv: string; data: string }, keyHex: string): Promise<any> {
    try {
      const iv = CryptoJS.enc.Base64.parse(encrypted.iv);
      const decrypted = CryptoJS.AES.decrypt(encrypted.data, CryptoJS.enc.Hex.parse(keyHex), {
        iv: iv,
        mode: CryptoJS.mode.CBC,
        padding: CryptoJS.pad.Pkcs7
      });

      const decryptedText = decrypted.toString(CryptoJS.enc.Utf8);
      if (!decryptedText) throw new Error("解密失败：结果为空");
      
      return JSON.parse(decryptedText);
    } catch (e) {
      console.error("Decryption error:", e);
      throw new Error("访问受限：密钥不正确或数据包已损坏。");
    }
  }
};
