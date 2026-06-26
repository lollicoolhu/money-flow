-- Admin TOTP 两步验证配置表
CREATE TABLE IF NOT EXISTS admin_config (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
-- key 说明:
--   totp_secret    Base32 编码的 TOTP 密钥
--   totp_confirmed '1' 表示已通过首次验证，正式启用
--   session_secret HMAC-SHA256 签名密钥（随机 32 字节 hex）
