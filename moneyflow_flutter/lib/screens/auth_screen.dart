import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/database_service.dart';
import '../services/encryption_service.dart';
import '../models/user.dart';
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
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0a0c10), Color(0xFF1a1c20)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.03),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF60A5FA), Color(0xFF818CF8)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.account_balance_wallet, color: Colors.white, size: 32),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'MoneyFlow',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '智能收支管家',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
                  const SizedBox(height: 32),
                  // 服务器模式才显示账户名和密码
                  if (!_useMockMode) ...[
                    TextField(
                      controller: _usernameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: '账户名称',
                        labelStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.05),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: '密码',
                        labelStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.05),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                  // 本地模式提示
                  if (_useMockMode) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, color: Colors.amber, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '本地模式下数据仅存储在此设备，不会同步到云端',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.withOpacity(0.2)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _error!,
                              style: const TextStyle(color: Colors.red, fontSize: 12),
                            ),
                          ),
                          if (_error!.contains('未找到'))
                            TextButton(
                              onPressed: () => setState(() => _isLogin = false),
                              child: const Text('去注册'),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _handleSubmit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _loading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              _useMockMode 
                                  ? '开始使用' 
                                  : (_isLogin ? '登录' : '创建新账户'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => setState(() {
                      _showSettings = !_showSettings;
                    }),
                    child: Text(
                      _showSettings ? '隐藏高级设置' : '高级设置',
                      style: TextStyle(color: Colors.white.withOpacity(0.5)),
                    ),
                  ),
                  if (_showSettings) ...[
                    const SizedBox(height: 16),
                    // 演示模式开关
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _useMockMode 
                            ? Colors.amber.withOpacity(0.1)
                            : Colors.white.withOpacity(0.03),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _useMockMode
                              ? Colors.amber.withOpacity(0.3)
                              : Colors.white.withOpacity(0.1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _useMockMode ? Icons.smartphone : Icons.cloud,
                            color: _useMockMode ? Colors.amber : Colors.white.withOpacity(0.5),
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
                                    color: _useMockMode ? Colors.amber : Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  _useMockMode 
                                      ? '数据存储在本地'
                                      : '连接到远程服务器同步',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.5),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: _useMockMode,
                            onChanged: (value) {
                              setState(() => _useMockMode = value);
                            },
                            activeColor: Colors.amber,
                          ),
                        ],
                      ),
                    ),
                    if (!_useMockMode) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _serverUrlController,
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                        onChanged: (_) {
                          // 输入变化时重置连接状态
                          setState(() => _serverConnected = null);
                        },
                        decoration: InputDecoration(
                          labelText: '服务器 API 地址',
                          hintText: 'https://iwaller.2010100.xyz/api',
                          hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                          labelStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                          filled: true,
                          fillColor: Colors.black.withOpacity(0.2),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          suffixIcon: _testingConnection
                              ? const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white54,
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
                                        ? Colors.white54
                                        : _serverConnected!
                                            ? Colors.green
                                            : Colors.red,
                                  ),
                                  onPressed: _testConnection,
                                  tooltip: '测试连接',
                                ),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 16),
                  // 服务器模式才显示登录/注册切换
                  if (!_useMockMode)
                    TextButton(
                      onPressed: () => setState(() => _isLogin = !_isLogin),
                      child: Text(
                        _isLogin ? '还没有账户？立即注册' : '已有账户？立即登录',
                        style: TextStyle(color: Colors.white.withOpacity(0.7)),
                      ),
                    ),
                ],
              ),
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
