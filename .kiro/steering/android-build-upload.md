# Android 打包与上传规则

## 打包命令

在 `moneyflow_flutter` 目录下执行：

```bash
flutter build apk --release
```

生成的 APK 位置：`build/app/outputs/flutter-apk/app-release.apk`

## 上传到 Zealot

打包完成后，执行以下命令上传到 Zealot 分发平台：

```bash
curl -X POST \
  -F "file=@build/app/outputs/flutter-apk/app-release.apk" \
  -F "channel_key=2b46640d6ffcf86291ae06712b839981" \
  -F "token=15196d6f267d57cc63e550c2a317065d" \
  "http://155.94.144.13/api/apps/upload"
```

## Zealot 平台信息

- 地址：http://155.94.144.13
- 域名：https://deploy.2010100.xyz （DNS 生效后可用）
- 账号：admin@wishtoday.buzz
- 密码：hth@hang

## 上传参数说明

| 参数 | 值 | 说明 |
|------|-----|------|
| channel_key | 2b46640d6ffcf86291ae06712b839981 | MoneyFlow Android 渠道 |
| token | 15196d6f267d57cc63e550c2a317065d | API 认证 token |

## 上传成功后

上传成功会返回 JSON，包含：
- `release_url`: 发布页面链接
- `install_url`: 安装下载链接
- `qrcode_url`: 二维码链接
