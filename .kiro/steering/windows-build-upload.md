# Windows 打包与上传规则

## 打包命令

在 `moneyflow_flutter` 目录下执行：

```bash
flutter build windows --release
```

生成的可执行文件位置：`build/windows/x64/runner/Release/moneyflow_flutter.exe`

## 打包为 ZIP

Windows 应用需要打包所有依赖文件：

```bash
# 进入 Release 目录
cd build/windows/x64/runner/Release

# 打包为 ZIP（使用 PowerShell）
Compress-Archive -Path * -DestinationPath ../../../../../moneyflow-windows-release.zip -Force

# 返回项目根目录
cd ../../../../../
```

或使用一键脚本（在项目根目录）：

```bash
cd moneyflow_flutter/build/windows/x64/runner/Release && tar -a -c -f ../../../../../moneyflow-windows-release.zip * && cd ../../../../../
```

生成的 ZIP 位置：`moneyflow_flutter/moneyflow-windows-release.zip`

## 上传到 Zealot

打包完成后，执行以下命令上传到 Zealot 分发平台：

```bash
curl -X POST \
  -F "file=@moneyflow_flutter/moneyflow-windows-release.zip" \
  -F "channel_key=2b46640d6ffcf86291ae06712b839981" \
  -F "token=15196d6f267d57cc63e550c2a317065d" \
  "http://155.94.144.13/api/apps/upload"
```

> 注意：Windows 版本使用与 Android 相同的渠道 key，Zealot 会自动识别平台

## Zealot 平台信息

- 地址：http://155.94.144.13
- 域名：https://deploy.2010100.xyz （DNS 生效后可用）
- 账号：admin@wishtoday.buzz
- 密码：hth@hang

## 上传参数说明

| 参数 | 值 | 说明 |
|------|-----|------|
| channel_key | 2b46640d6ffcf86291ae06712b839981 | MoneyFlow 渠道（Android/Windows 共用） |
| token | 15196d6f267d57cc63e550c2a317065d | API 认证 token |

## Windows 应用包含文件

Release 目录包含以下必需文件：
- `moneyflow_flutter.exe` - 主程序
- `flutter_windows.dll` - Flutter 运行时
- `*.dll` - 其他依赖库
- `data/` - 资源文件目录

所有文件都需要一起打包分发。

## 安装说明

用户下载后：
1. 解压 ZIP 文件到任意目录
2. 双击 `moneyflow_flutter.exe` 运行
3. 首次运行可能需要安装 Visual C++ Redistributable

## 上传成功后

上传成功会返回 JSON，包含：
- `release_url`: 发布页面链接
- `install_url`: 下载链接
- `qrcode_url`: 二维码链接
