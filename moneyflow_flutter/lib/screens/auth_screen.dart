import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/database_service.dart';
import '../services/encryption_service.dart';
import '../models/user.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _serverUrlController = TextEditingController();
  
  bool _isLogin = true;
  bool _loading = false;
  String? _error;
  bool _showSettings = false;
  bool _useMockMode = false;
  bool _testingConnection = false;
  bool? _serverConnected; // null=未测试, true=连接成功, false=连接失败

  @override
  void initState() {
    super.initState();
    _initializeSettings();
  }

  Future<void> _initializeSettings() async {
    await DatabaseService.initialize();
    setState(() {
      _useMockMode = DatabaseService.isMock;
      _serverUrlController.text = DatabaseService.url;
    });
    // 自动测试连接
    if (!_useMockMode) {
      _testConnection();
    }
  }

  Future<void> _testConnection() async {
    setState(() {
      _testingConnection = true;
      _serverConnected = null;
    });
    
    final url = _serverUrlController.text.isNotEmpty 
        ? _serverUrlController.text 
        : DatabaseService.url;
    final connected = await DatabaseService.testConnection(url);
    
    if (mounted) {
      setState(() {
        _testingConnection = false;
        _serverConnected = connected;
      });
    }
  }

  Future<void> _handleSubmit() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // 保存设置
      if (_serverUrlController.text.isNotEmpty) {
        await DatabaseService.setServerUrl(_serverUrlController.text);
      }
      await DatabaseService.setMockMode(_useMockMode);

      // 本地模式：直接进入，使用固定的本地用户和固定的 salt
      if (_useMockMode) {
        // 使用固定的 Base64 编码的 salt，确保每次生成相同的 key
        const fixedSalt = 'bG9jYWxfbW9kZV9zYWx0'; // base64 of 'local_mode_salt'
        final localUser = User(username: 'local_user', salt: fixedSalt);
        final key = await EncryptionService.deriveKey('local_password', fixedSalt);
        
        if (!mounted) return;
        await context.read<AppProvider>().login(localUser, key);
        
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const HomeScreen()),
          );
        }
        return;
      }

      final username = _usernameController.text;
      final password = _passwordController.text;

      if (_isLogin) {
        final user = await DatabaseService.findUser(username);
        if (user == null) {
          setState(() {
            _error = '未找到该账户，是否立即注册一个？';
            _loading = false;
          });
          return;
        }

        final key = await EncryptionService.deriveKey(password, user.salt);
        if (!mounted) return;
        
        await context.read<AppProvider>().login(
          user,
          key,
        );
        
        // 登录成功，导航到主页
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const HomeScreen()),
          );
        }
      } else {
        final salt = EncryptionService.generateSalt();
        final newUser = User(username: username, salt: salt);
        final key = await EncryptionService.deriveKey(password, salt);
        
        await DatabaseService.registerUser(newUser);
        if (!mounted) return;
        
        await context.read<AppProvider>().login(
          newUser,
          key,
        );
        
        // 注册成功，导航到主页
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const HomeScreen()),
          );
        }
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF121412) : AppColors.background;
    final cardBg = isDark ? const Color(0xFF1e201e) : AppColors.background;
    final textColor = isDark ? Colors.white : AppColors.nearBlack;
    final mutedColor = isDark ? AppColors.gray : AppColors.gray;
    final inputFill = isDark ? const Color(0xFF262826) : AppColors.lightSurface.withOpacity(0.5);
    final borderColor = isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor;

    return Scaffold(
      backgroundColor: bgColor,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: borderColor, width: 1),
              boxShadow: [
                BoxShadow(
                  color: AppColors.ringColor,
                  blurRadius: 0,
                  offset: const Offset(0, 0),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Logo
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.wiseGreen,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet,
                    color: AppColors.darkGreen,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'MoneyFlow',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '智能收支管家',
                  style: TextStyle(
                    fontSize: 13,
                    color: mutedColor,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 32),

                // 服务器模式才显示账户名和密码
                if (!_useMockMode) ...[
                  TextField(
                    controller: _usernameController,
                    style: TextStyle(color: textColor, fontFamily: 'Inter'),
                    decoration: InputDecoration(
                      labelText: '账户名称',
                      filled: true,
                      fillColor: inputFill,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: borderColor, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: isDark ? AppColors.wiseGreen : AppColors.nearBlack,
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    style: TextStyle(color: textColor, fontFamily: 'Inter'),
                    decoration: InputDecoration(
                      labelText: '密码',
                      filled: true,
                      fillColor: inputFill,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: borderColor, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: isDark ? AppColors.wiseGreen : AppColors.nearBlack,
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ],

                // 本地模式提示
                if (_useMockMode) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFFFFF8E1).withOpacity(0.1)
                          : const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? AppColors.warningYellow.withOpacity(0.3)
                            : AppColors.warningYellow.withOpacity(0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: AppColors.warningYellow,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '本地模式下数据仅存储在此设备',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 12,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.dangerRed.withOpacity(0.1)
                          : AppColors.dangerRed.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? AppColors.dangerRed.withOpacity(0.3)
                            : AppColors.dangerRed.withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: AppColors.dangerRed,
                              fontSize: 12,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ),
                        if (_error!.contains('未找到'))
                          TextButton(
                            onPressed: () => setState(() => _isLogin = false),
                            child: const Text(
                              '去注册',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // 主按钮
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _handleSubmit,
                    child: _loading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.darkGreen,
                              ),
                            ),
                          )
                        : Text(
                            _useMockMode
                                ? '开始使用'
                                : (_isLogin ? '登录' : '创建新账户'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Inter',
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 14),

                TextButton(
                  onPressed: () => setState(() => _showSettings = !_showSettings),
                  child: Text(
                    _showSettings ? '隐藏高级设置' : '高级设置',
                    style: TextStyle(
                      color: mutedColor,
                      fontSize: 13,
                      fontFamily: 'Inter',
                    ),
                  ),
                ),

                if (_showSettings) ...[
                  const SizedBox(height: 14),

                  // 本地/服务器模式开关
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _useMockMode
                          ? (isDark
                              ? AppColors.lightMint.withOpacity(0.1)
                              : AppColors.lightMint)
                          : inputFill,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _useMockMode
                            ? (isDark
                                ? AppColors.wiseGreen.withOpacity(0.3)
                                : AppColors.wiseGreen.withOpacity(0.5))
                            : borderColor,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _useMockMode ? Icons.smartphone : Icons.cloud,
                          color: _useMockMode
                              ? AppColors.wiseGreen
                              : mutedColor,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _useMockMode ? '本地模式' : '服务器模式',
                                style: TextStyle(
                                  color: textColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  fontFamily: 'Inter',
                                ),
                              ),
                              Text(
                                _useMockMode
                                    ? '数据存储在本地'
                                    : '连接到远程服务器',
                                style: TextStyle(
                                  color: mutedColor,
                                  fontSize: 11,
                                  fontFamily: 'Inter',
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _useMockMode,
                          onChanged: (value) => setState(() => _useMockMode = value),
                        ),
                      ],
                    ),
                  ),

                  if (!_useMockMode) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _serverUrlController,
                      style: TextStyle(color: textColor, fontSize: 13, fontFamily: 'Inter'),
                      onChanged: (_) => setState(() => _serverConnected = null),
                      decoration: InputDecoration(
                        labelText: '服务器 API 地址',
                        hintText: 'https://iwaller.2010100.xyz/api',
                        hintStyle: TextStyle(
                          color: mutedColor.withOpacity(0.6),
                          fontSize: 12,
                        ),
                        filled: true,
                        fillColor: inputFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: borderColor, width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark ? AppColors.wiseGreen : AppColors.nearBlack,
                            width: 1,
                          ),
                        ),
                        suffixIcon: _testingConnection
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.gray,
                                  ),
                                ),
                              )
                            : IconButton(
                                icon: Icon(
                                  _serverConnected == null
                                      ? Icons.wifi_find
                                      : _serverConnected!
                                          ? Icons.check_circle
                                          : Icons.error,
                                  color: _serverConnected == null
                                      ? mutedColor
                                      : _serverConnected!
                                          ? AppColors.positiveGreen
                                          : AppColors.dangerRed,
                                ),
                                onPressed: _testConnection,
                                tooltip: '测试连接',
                              ),
                      ),
                    ),
                  ],
                ],

                const SizedBox(height: 14),

                // 服务器模式才显示登录/注册切换
                if (!_useMockMode)
                  TextButton(
                    onPressed: () => setState(() => _isLogin = !_isLogin),
                    child: Text(
                      _isLogin ? '还没有账户？立即注册' : '已有账户？立即登录',
                      style: TextStyle(
                        color: mutedColor,
                        fontSize: 13,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _serverUrlController.dispose();
    super.dispose();
  }
}
