import 'package:flutter/material.dart';
import '../../theme/flow_theme.dart';

/// Section header used by Accounts / Transactions / Ledger / More: a small
/// uppercase eyebrow caption above a large title, an optional subtitle, and
/// optional trailing action.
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

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // 横向 eyebrow 小标签（大写，压在大标题上方）
        Text(
          caption,
          style: FlowType.manrope(
            size: 11,
            weight: FontWeight.w600,
            color: c.muted,
            letterSpacing: 1.8,
          ),
        ),
        const SizedBox(height: 6),
        Row(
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
      ],
    );
  }
}

/// 固定表头页：[header] 固定在顶部不随滚动，[children] 在下方可滚动区域内滚动。
class FlowStickyHeaderPage extends StatelessWidget {
  final Widget header;
  final List<Widget> children;
  final double gap;

  const FlowStickyHeaderPage({
    super.key,
    required this.header,
    required this.children,
    this.gap = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        SizedBox(height: gap),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 20),
            children: children,
          ),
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
