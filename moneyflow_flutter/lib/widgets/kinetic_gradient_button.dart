import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// Kinetic Vault 设计系统的渐变按钮组件
class KineticGradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool enabled;

  const KineticGradientButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final bool isButtonEnabled = enabled && onPressed != null;

    return Opacity(
      opacity: isButtonEnabled ? 1.0 : 0.5,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment(-0.7, -0.7), // 大约 135 度 (从左上到右下)
            end: Alignment(0.7, 0.7),
            colors: [
              AppColors.kineticFinancialSlate,
              AppColors.kineticWarmBlue,
            ],
          ),
          borderRadius: BorderRadius.circular(100), // StadiumBorder 效果
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onPressed: isButtonEnabled ? onPressed : null,
            borderRadius: BorderRadius.circular(100),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: GoogleFonts.manrope(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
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
}
