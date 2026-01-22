#!/bin/bash

echo "MoneyFlow Flutter - 快速启动脚本"
echo "================================"
echo ""
echo "请选择运行平台："
echo "1) Web"
echo "2) macOS"
echo "3) Windows"
echo "4) iOS"
echo "5) Android"
echo ""
read -p "请输入选项 (1-5): " choice

case $choice in
  1)
    echo "启动 Web 版本..."
    flutter run -d chrome
    ;;
  2)
    echo "启动 macOS 版本..."
    flutter run -d macos
    ;;
  3)
    echo "启动 Windows 版本..."
    flutter run -d windows
    ;;
  4)
    echo "启动 iOS 版本..."
    flutter run -d ios
    ;;
  5)
    echo "启动 Android 版本..."
    flutter run -d android
    ;;
  *)
    echo "无效选项"
    exit 1
    ;;
esac
