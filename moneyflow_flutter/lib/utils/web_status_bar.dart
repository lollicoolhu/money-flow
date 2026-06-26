// 设置 web 端状态栏 / 地址栏颜色（<meta name="theme-color">）。
// Web 平台更新页面 meta，使移动浏览器的状态栏跟随 App 实际主题底色；
// 非 web 平台为空实现。
export 'web_status_bar_stub.dart'
    if (dart.library.html) 'web_status_bar_web.dart';
