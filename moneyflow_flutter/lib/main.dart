import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'providers/app_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/flow/flow_home_screen.dart';
import 'screens/pin_screen.dart';
import 'services/pin_service.dart';
import 'theme/flow_theme.dart';
import 'utils/web_status_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 预加载界面字体，减少首屏「框框」（字体未就绪时的缺字现象）。
  // 设 3 秒超时兜底，慢网络下也不会卡在 loading。
  try {
    await GoogleFonts.pendingFonts([
      GoogleFonts.manrope(),
      GoogleFonts.manrope(fontWeight: FontWeight.w700),
      GoogleFonts.spaceGrotesk(),
      GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w700),
    ]).timeout(const Duration(seconds: 3));
  } catch (_) {
    // 超时或失败不阻塞启动，字体会在运行时继续加载
  }

  runApp(const MyApp());
}

/// Color → "#RRGGBB"，供 web 状态栏 meta 使用。
String _hexColor(Color c) =>
    '#${(c.value & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppProvider(),
      child: Consumer<AppProvider>(
        builder: (context, provider, _) {
          // Flow redesign is now the default UI for the whole app.
          final ThemeData lightTheme = FlowTheme.light();
          final ThemeData darkTheme = FlowTheme.dark();
          ThemeMode themeMode;

          switch (provider.appBrightness) {
            case 'light':
              themeMode = ThemeMode.light;
              break;
            case 'dark':
              themeMode = ThemeMode.dark;
              break;
            default:
              themeMode = ThemeMode.system;
          }

          return MaterialApp(
            title: 'MoneyFlow',
            debugShowCheckedModeBanner: false,
            theme: lightTheme,
            darkTheme: darkTheme,
            themeMode: themeMode,
            scrollBehavior: AppScrollBehavior(),
            builder: (context, child) {
              // Web：状态栏/地址栏颜色跟随 App 实际解析后的主题底色
              // （themeMode==system 时由这里得到真实生效的亮/暗），
              // 修复浅色主题下状态栏仍为深色、以及与系统深浅色不一致的问题。
              setWebStatusBarColor(_hexColor(Theme.of(context).scaffoldBackgroundColor));
              return child ?? const SizedBox.shrink();
            },
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}

/// 启动屏幕，用于检查自动登录
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAutoLogin();
  }

  Future<void> _checkAutoLogin() async {
    final provider = context.read<AppProvider>();

    // 尝试自动登录
    final success = await provider.tryAutoLogin();

    if (!mounted) return;

    // 根据结果导航到相应页面
    if (success) {
      // 自动登录成功，检查是否需要 PIN 验证
      final pinEnabled = await PinService.isPinEnabled();
      if (pinEnabled) {
        // 需要 PIN 验证
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (ctx) => PinScreen(
              mode: PinScreenMode.verify,
              onSuccess: () {
                Navigator.of(ctx).pushReplacement(
                  MaterialPageRoute(builder: (_) => const FlowHomeScreen()),
                );
              },
            ),
          ),
        );
      } else {
        // 不需要 PIN，直接进入主页
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const FlowHomeScreen()),
        );
      }
    } else {
      // 自动登录失败，显示登录页
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AuthScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'MoneyFlow',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurface,
                fontFamily: 'Inter',
              ),
            ),
            const SizedBox(height: 48),
            CircularProgressIndicator(
              valueColor:
                  AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
              strokeWidth: 2,
            ),
            const SizedBox(height: 16),
            Text(
              '正在加载...',
              style: TextStyle(
                fontSize: 14,
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontFamily: 'Inter',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

