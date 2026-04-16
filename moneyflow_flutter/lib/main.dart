import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/app_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/pin_screen.dart';
import 'services/pin_service.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppProvider(),
      child: Consumer<AppProvider>(
        builder: (context, provider, _) {
          ThemeData lightTheme;
          ThemeData darkTheme;
          ThemeMode themeMode;

          if (provider.appThemeMode == 'premium') {
            lightTheme = AppTheme.premiumLedger();
            darkTheme = AppTheme.premiumLedger();
          } else if (provider.appThemeMode == 'airbnb') {
            lightTheme = AppTheme.airbnbLight();
            darkTheme = AppTheme.airbnbDark();
          } else {
            lightTheme = AppTheme.light();
            darkTheme = AppTheme.dark();
          }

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
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                );
              },
            ),
          ),
        );
      } else {
        // 不需要 PIN，直接进入主页
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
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
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                Icons.account_balance_wallet,
                color: theme.colorScheme.onPrimary,
                size: 40,
              ),
            ),
            const SizedBox(height: 24),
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
              valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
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
