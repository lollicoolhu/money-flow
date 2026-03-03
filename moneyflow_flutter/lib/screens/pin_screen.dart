import 'package:flutter/material.dart';
import '../services/pin_service.dart';
import '../services/biometric_service.dart';

enum PinScreenMode {
  verify,   // 验证 PIN
  setup,    // 设置新 PIN
  change,   // 修改 PIN
}

class PinScreen extends StatefulWidget {
  final PinScreenMode mode;
  final VoidCallback? onSuccess;
  final VoidCallback? onCancel;

  const PinScreen({
    super.key,
    required this.mode,
    this.onSuccess,
    this.onCancel,
  });

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  String _pin = '';
  String _confirmPin = '';
  String _oldPin = '';
  bool _isConfirming = false;
  bool _isVerifyingOld = true;
  String _errorMessage = '';
  bool _canUseBiometric = false;
  bool _biometricEnabled = false;

  @override
  void initState() {
    super.initState();
    _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    if (widget.mode == PinScreenMode.verify) {
      final canUse = await BiometricService.canCheckBiometrics();
      final enabled = await PinService.isBiometricEnabled();
      setState(() {
        _canUseBiometric = canUse;
        _biometricEnabled = enabled;
      });
      
      // 自动尝试生物识别
      if (canUse && enabled) {
        _authenticateWithBiometric();
      }
    }
  }

  Future<void> _authenticateWithBiometric() async {
    final success = await BiometricService.authenticate(
      reason: '验证身份以解锁应用',
    );
    if (success && mounted) {
      widget.onSuccess?.call();
    }
  }

  void _onNumberPressed(String number) {
    if (_pin.length < 6) {
      setState(() {
        _pin += number;
        _errorMessage = '';
      });
      
      if (_pin.length == 6) {
        _handlePinComplete();
      }
    }
  }

  void _onDeletePressed() {
    if (_pin.isNotEmpty) {
      setState(() {
        _pin = _pin.substring(0, _pin.length - 1);
        _errorMessage = '';
      });
    }
  }

  Future<void> _handlePinComplete() async {
    switch (widget.mode) {
      case PinScreenMode.verify:
        final valid = await PinService.verifyPin(_pin);
        if (valid) {
          widget.onSuccess?.call();
        } else {
          setState(() {
            _pin = '';
            _errorMessage = 'PIN 码错误，请重试';
          });
        }
        break;
        
      case PinScreenMode.setup:
        if (!_isConfirming) {
          setState(() {
            _confirmPin = _pin;
            _pin = '';
            _isConfirming = true;
          });
        } else {
          if (_pin == _confirmPin) {
            await PinService.setPin(_pin);
            if (mounted) {
              widget.onSuccess?.call();
            }
          } else {
            setState(() {
              _pin = '';
              _confirmPin = '';
              _isConfirming = false;
              _errorMessage = 'PIN 码不一致，请重新设置';
            });
          }
        }
        break;
        
      case PinScreenMode.change:
        if (_isVerifyingOld) {
          final valid = await PinService.verifyPin(_pin);
          if (valid) {
            setState(() {
              _oldPin = _pin;
              _pin = '';
              _isVerifyingOld = false;
            });
          } else {
            setState(() {
              _pin = '';
              _errorMessage = '原 PIN 码错误';
            });
          }
        } else if (!_isConfirming) {
          setState(() {
            _confirmPin = _pin;
            _pin = '';
            _isConfirming = true;
          });
        } else {
          if (_pin == _confirmPin) {
            await PinService.changePin(_oldPin, _pin);
            if (mounted) {
              widget.onSuccess?.call();
            }
          } else {
            setState(() {
              _pin = '';
              _confirmPin = '';
              _isConfirming = false;
              _errorMessage = 'PIN 码不一致，请重新设置';
            });
          }
        }
        break;
    }
  }

  String get _title {
    switch (widget.mode) {
      case PinScreenMode.verify:
        return '输入 PIN 码';
      case PinScreenMode.setup:
        return _isConfirming ? '确认 PIN 码' : '设置 PIN 码';
      case PinScreenMode.change:
        if (_isVerifyingOld) return '输入原 PIN 码';
        return _isConfirming ? '确认新 PIN 码' : '输入新 PIN 码';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
      appBar: widget.mode != PinScreenMode.verify ? AppBar(
        title: Text(widget.mode == PinScreenMode.setup ? '设置 PIN 码' : '修改 PIN 码'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onCancel ?? () => Navigator.pop(context),
        ),
      ) : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 48),
                // 标题
                Text(
                  _title,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '请输入 6 位数字',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 32),
                
                // PIN 显示
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(6, (index) {
                    final filled = index < _pin.length;
                    return Container(
                      width: 16,
                      height: 16,
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled 
                            ? Theme.of(context).primaryColor 
                            : Colors.transparent,
                        border: Border.all(
                          color: filled 
                              ? Theme.of(context).primaryColor 
                              : Colors.grey.shade400,
                          width: 2,
                        ),
                      ),
                    );
                  }),
                ),
                
                // 错误信息
                const SizedBox(height: 24),
                SizedBox(
                  height: 20,
                  child: _errorMessage.isNotEmpty
                      ? Text(
                          _errorMessage,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 14,
                          ),
                        )
                      : null,
                ),
                
                const SizedBox(height: 32),
                
                // 数字键盘
                _buildNumberPad(isDark),
                
                // 生物识别按钮
                if (widget.mode == PinScreenMode.verify && _canUseBiometric && _biometricEnabled)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: TextButton.icon(
                      onPressed: _authenticateWithBiometric,
                      icon: const Icon(Icons.fingerprint),
                      label: const Text('使用生物识别'),
                    ),
                  ),
                
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNumberPad(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 48),
      child: Column(
        children: [
          _buildNumberRow(['1', '2', '3'], isDark),
          const SizedBox(height: 16),
          _buildNumberRow(['4', '5', '6'], isDark),
          const SizedBox(height: 16),
          _buildNumberRow(['7', '8', '9'], isDark),
          const SizedBox(height: 16),
          _buildNumberRow(['', '0', 'del'], isDark),
        ],
      ),
    );
  }

  Widget _buildNumberRow(List<String> numbers, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: numbers.map((n) {
        if (n.isEmpty) {
          return const SizedBox(width: 72, height: 72);
        }
        if (n == 'del') {
          return _buildKeyButton(
            child: const Icon(Icons.backspace_outlined),
            onPressed: _onDeletePressed,
            isDark: isDark,
          );
        }
        return _buildKeyButton(
          child: Text(
            n,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          onPressed: () => _onNumberPressed(n),
          isDark: isDark,
        );
      }).toList(),
    );
  }

  Widget _buildKeyButton({
    required Widget child,
    required VoidCallback onPressed,
    required bool isDark,
  }) {
    return Material(
      color: isDark ? Colors.grey.shade800 : Colors.white,
      borderRadius: BorderRadius.circular(36),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(36),
        child: Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}
