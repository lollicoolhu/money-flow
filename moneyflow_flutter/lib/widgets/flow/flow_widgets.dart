import 'package:flutter/material.dart';
import '../../theme/flow_theme.dart';

/// Vertical editorial caption ("RESERVOIRS", "STREAM", ...) rendered bottom-up
/// along the left edge, mirroring the design's `writing-mode:vertical-rl`.
class FlowVerticalLabel extends StatelessWidget {
  final String text;
  final double fontSize;
  const FlowVerticalLabel(this.text, {super.key, this.fontSize = 10});

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    return RotatedBox(
      quarterTurns: 3,
      child: Text(
        text,
        style: FlowType.manrope(
          size: fontSize,
          weight: FontWeight.w600,
          color: c.muted,
          letterSpacing: fontSize * 0.3,
        ),
      ),
    );
  }
}

/// Section header used by Accounts / Transactions / Ledger / More: a vertical
/// caption beside a large title, an optional subtitle, and optional trailing
/// action.
class FlowSectionHeader extends StatelessWidget {
  final String caption;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final double titleSize;

  const FlowSectionHeader({
    super.key,
    required this.caption,
    required this.title,
    this.subtitle,
    this.trailing,
    this.titleSize = 40,
  });

  // 左侧竖向装饰栏的固定宽度。竖排文字脱离正常布局流（用 Stack 定位），
  // 因此 caption 再长也不会撑高表头、不会把右侧标题/内容往下推。
  static const double _railWidth = 24;

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // 内容：标题 + 副标题 + 可选 trailing，整体右移让出左侧装饰栏
        Padding(
          padding: const EdgeInsets.only(left: _railWidth),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: FlowType.grotesk(
                        size: titleSize,
                        weight: FontWeight.w700,
                        color: c.text,
                        letterSpacing: -titleSize * 0.02,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: FlowType.manrope(size: 13, color: c.muted),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2, left: 8),
                  child: trailing!,
                ),
            ],
          ),
        ),
        // 竖向装饰文字：固定贴左、底对齐，脱离布局流（过长则向上溢出，不影响内容）
        Positioned(
          left: 0,
          bottom: 2,
          child: FlowVerticalLabel(caption),
        ),
      ],
    );
  }
}

/// A pill button with border + soft surface, used for header actions.
class FlowPillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const FlowPillButton({super.key, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: c.surface2,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.border),
          ),
          child: Text(
            label,
            style: FlowType.manrope(
              size: 13,
              weight: FontWeight.w600,
              color: c.text2,
            ),
          ),
        ),
      ),
    );
  }
}

/// Two fixed ambient radial glows behind all Flow content.
class FlowAmbientGlow extends StatelessWidget {
  const FlowAmbientGlow({super.key});

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -180,
            left: -120,
            child: _glow(520, c.accent.withOpacity(c.isDark ? 0.14 : 0.10)),
          ),
          Positioned(
            bottom: -220,
            right: -140,
            child: _glow(560, c.income.withOpacity(0.12)),
          ),
        ],
      ),
    );
  }

  Widget _glow(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withOpacity(0)],
          stops: const [0, 0.68],
        ),
      ),
    );
  }
}
