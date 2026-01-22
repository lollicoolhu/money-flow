import 'package:flutter/material.dart';

class Responsive {
  /// 判断是否为手机
  static bool isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < 650;
  }

  /// 判断是否为平板
  static bool isTablet(BuildContext context) {
    return MediaQuery.of(context).size.width >= 650 &&
        MediaQuery.of(context).size.width < 1100;
  }

  /// 判断是否为桌面
  static bool isDesktop(BuildContext context) {
    return MediaQuery.of(context).size.width >= 1100;
  }

  /// 获取最大内容宽度
  static double getMaxWidth(BuildContext context) {
    if (isMobile(context)) {
      return double.infinity;
    } else if (isTablet(context)) {
      return 900;
    } else {
      return 1400;
    }
  }

  /// 获取列数
  static int getCrossAxisCount(BuildContext context) {
    if (isMobile(context)) {
      return 1;
    } else if (isTablet(context)) {
      return 2;
    } else {
      return 3;
    }
  }
}
