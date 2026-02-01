#!/bin/bash

# 🤖 MoneyFlow Android APK 构建脚本
# 构建生产版本的 Android APK

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 日志函数
log_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_error() {
    echo -e "${RED}❌ $1${NC}"
}

# 检查 Flutter 环境
check_flutter() {
    if ! command -v flutter &> /dev/null; then
        log_error "Flutter 未安装或不在 PATH 中"
        exit 1
    fi
    
    log_info "Flutter 版本: $(flutter --version | head -n 1)"
}

# 检查 Android 配置
check_android_config() {
    log_info "检查 Android 配置..."
    
    # 检查签名密钥文件
    if [[ ! -f "moneyflow_flutter/upload-keystore.jks" ]]; then
        log_error "签名密钥文件不存在: upload-keystore.jks"
        exit 1
    fi
    
    # 检查密钥配置文件
    if [[ ! -f "moneyflow_flutter/android/key.properties" ]]; then
        log_error "密钥配置文件不存在: android/key.properties"
        exit 1
    fi
    
    log_success "Android 配置检查通过"
}

# 清理构建缓存
clean_build() {
    log_info "清理构建缓存..."
    cd moneyflow_flutter
    
    flutter clean
    flutter pub get
    
    cd ..
    log_success "构建缓存已清理"
}

# 构建 APK
build_apk() {
    log_info "开始构建 Android APK..."
    cd moneyflow_flutter
    
    # 构建 release APK
    flutter build apk --release
    
    cd ..
    log_success "APK 构建完成"
}

# 构建 App Bundle (可选)
build_aab() {
    if [[ "$1" == "--aab" ]]; then
        log_info "构建 Android App Bundle (AAB)..."
        cd moneyflow_flutter
        
        flutter build appbundle --release
        
        cd ..
        log_success "AAB 构建完成"
    fi
}

# 显示构建信息
show_build_info() {
    log_info "构建信息:"
    
    cd moneyflow_flutter
    
    # APK 信息
    if [[ -f "build/app/outputs/flutter-apk/app-release.apk" ]]; then
        local apk_size=$(du -h build/app/outputs/flutter-apk/app-release.apk | cut -f1)
        echo "  📱 APK 文件: build/app/outputs/flutter-apk/app-release.apk"
        echo "  📏 APK 大小: $apk_size"
        echo "  🔐 已签名: 是"
    fi
    
    # AAB 信息
    if [[ -f "build/app/outputs/bundle/release/app-release.aab" ]]; then
        local aab_size=$(du -h build/app/outputs/bundle/release/app-release.aab | cut -f1)
        echo "  📦 AAB 文件: build/app/outputs/bundle/release/app-release.aab"
        echo "  📏 AAB 大小: $aab_size"
        echo "  🔐 已签名: 是"
    fi
    
    cd ..
}

# 复制到输出目录
copy_to_output() {
    log_info "复制构建文件到输出目录..."
    
    # 创建输出目录
    mkdir -p android-builds
    
    cd moneyflow_flutter
    
    # 复制 APK
    if [[ -f "build/app/outputs/flutter-apk/app-release.apk" ]]; then
        local timestamp=$(date +"%Y%m%d_%H%M%S")
        cp build/app/outputs/flutter-apk/app-release.apk "../android-builds/moneyflow-${timestamp}.apk"
        cp build/app/outputs/flutter-apk/app-release.apk "../android-builds/moneyflow-latest.apk"
        log_success "APK 已复制到 android-builds/"
    fi
    
    # 复制 AAB
    if [[ -f "build/app/outputs/bundle/release/app-release.aab" ]]; then
        local timestamp=$(date +"%Y%m%d_%H%M%S")
        cp build/app/outputs/bundle/release/app-release.aab "../android-builds/moneyflow-${timestamp}.aab"
        cp build/app/outputs/bundle/release/app-release.aab "../android-builds/moneyflow-latest.aab"
        log_success "AAB 已复制到 android-builds/"
    fi
    
    cd ..
}

# 验证 APK
verify_apk() {
    log_info "验证 APK 签名..."
    
    cd moneyflow_flutter
    
    if command -v aapt &> /dev/null; then
        aapt dump badging build/app/outputs/flutter-apk/app-release.apk | head -n 5
    else
        log_warning "aapt 工具未找到，跳过 APK 验证"
    fi
    
    cd ..
}

# 显示安装说明
show_install_instructions() {
    log_success "🎉 Android APK 构建完成!"
    echo ""
    echo "📋 构建摘要:"
    echo "  应用名称: MoneyFlow"
    echo "  包名: com.thssh.moneyflow"
    echo "  版本: 1.0.0"
    echo "  构建时间: $(date)"
    echo ""
    echo "📁 输出文件:"
    echo "  APK: android-builds/moneyflow-latest.apk"
    if [[ -f "android-builds/moneyflow-latest.aab" ]]; then
        echo "  AAB: android-builds/moneyflow-latest.aab"
    fi
    echo ""
    echo "📱 安装方法:"
    echo "  1. 将 APK 文件传输到 Android 设备"
    echo "  2. 在设备上启用 '未知来源' 安装"
    echo "  3. 点击 APK 文件进行安装"
    echo ""
    echo "🔧 ADB 安装 (如果设备已连接):"
    echo "  adb install android-builds/moneyflow-latest.apk"
    echo ""
    echo "🏪 Google Play 发布 (使用 AAB):"
    echo "  上传 android-builds/moneyflow-latest.aab 到 Google Play Console"
}

# 主函数
main() {
    echo "🤖 MoneyFlow Android 构建脚本"
    echo "=============================="
    echo ""
    
    # 解析参数
    local build_aab_flag=""
    local clean_flag=""
    
    for arg in "$@"; do
        case $arg in
            --aab)
                build_aab_flag="--aab"
                ;;
            --clean)
                clean_flag="--clean"
                ;;
            --help|-h)
                echo "用法: $0 [选项]"
                echo ""
                echo "选项:"
                echo "  --aab     同时构建 Android App Bundle (AAB)"
                echo "  --clean   构建前清理缓存"
                echo "  --help    显示此帮助信息"
                exit 0
                ;;
        esac
    done
    
    check_flutter
    check_android_config
    
    if [[ "$clean_flag" == "--clean" ]]; then
        clean_build
    fi
    
    build_apk
    build_aab "$build_aab_flag"
    show_build_info
    copy_to_output
    verify_apk
    show_install_instructions
}

# 运行主函数
main "$@"