import 'dart:html' as html;

String? _last;

/// 更新 <meta name="theme-color" id="mf-theme-color"> 的颜色。
/// 同值去重，避免每帧重复写 DOM。
void setWebStatusBarColor(String hex) {
  if (hex == _last) return;
  _last = hex;
  final el = html.document.querySelector('meta#mf-theme-color');
  el?.setAttribute('content', hex);
}
