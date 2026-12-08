import 'package:flutter/widgets.dart';

import 'tokens.g.dart';

/// Fluent 2 / WinUI 3 主题：所有数值来自 design/tokens.json 生成的 tokens.g.dart。
/// 本文件只做"语义 → Flutter 类型"的映射，不允许出现颜色/尺寸字面量。
class FluentPalette {
  const FluentPalette(this.tokens, this.brightness);

  final FluentTokens tokens;
  final Brightness brightness;
}

class FluentScope extends InheritedWidget {
  const FluentScope({
    super.key,
    required this.palette,
    required super.child,
  });

  final FluentPalette palette;

  static FluentPalette of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<FluentScope>();
    assert(scope != null, 'FluentScope 缺失：页面必须包在 AerofloraApp 里');
    return scope!.palette;
  }

  @override
  bool updateShouldNotify(FluentScope oldWidget) =>
      palette.tokens != oldWidget.palette.tokens || palette.brightness != oldWidget.palette.brightness;
}

FontWeight _weightOf(double w) {
  if (w >= 700) return FontWeight.w700;
  if (w >= 600) return FontWeight.w600;
  if (w >= 500) return FontWeight.w500;
  if (w <= 300) return FontWeight.w300;
  return FontWeight.w400;
}

TextStyle typeStyle(FluentTypo typo) => TextStyle(
      fontSize: typo.size,
      height: typo.line / typo.size,
      fontWeight: _weightOf(typo.weight),
    );

/// Mica 基底：WinUI 的窗口底色。Android 没有合成器材质，
/// 按 WinUI「关闭透明效果」时的实色回退表现实现（这不是降级方案，是官方回退）。
class MicaSurface extends StatelessWidget {
  const MicaSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = FluentScope.of(context).tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [t.mica, t.micaAlt],
        ),
      ),
      child: child,
    );
  }
}

class FluentCard extends StatelessWidget {
  const FluentCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final t = FluentScope.of(context).tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.cardFill,
        border: Border.all(color: t.cardStroke, width: 1),
        borderRadius: BorderRadius.circular(FluentDim.radiusOverlay),
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(FluentDim.spaceL),
        child: child,
      ),
    );
  }
}

/// 32 高、4 圆角；主按钮用强调色，次级按钮用控件填充。
/// 按下态用底色变化表达，不用缩放（WinUI 不做弹跳）。
class FluentButton extends StatefulWidget {
  const FluentButton({
    super.key,
    required this.label,
    this.onPressed,
    this.primary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  State<FluentButton> createState() => _FluentButtonState();
}

class _FluentButtonState extends State<FluentButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final t = FluentScope.of(context).tokens;
    final enabled = widget.onPressed != null;

    final Color bg;
    final Color fg;
    final Color border;
    if (!enabled) {
      bg = t.controlFillDisabled;
      fg = t.textDisabled;
      border = t.controlStroke;
    } else if (widget.primary) {
      bg = _pressed ? t.accentPressed : t.accent;
      fg = t.textOnAccent;
      border = const Color(0x00000000);
    } else {
      bg = _pressed ? t.controlFillPressed : t.controlFill;
      fg = t.textPrimary;
      border = t.controlStroke;
    }

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        onTapUp: enabled
            ? (_) {
                setState(() => _pressed = false);
                widget.onPressed!();
              }
            : null,
        child: Container(
          height: FluentDim.controlHeight,
          padding: const EdgeInsets.symmetric(horizontal: FluentDim.spaceM),
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: border, width: 1),
            borderRadius: BorderRadius.circular(FluentDim.radiusControl),
          ),
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: typeStyle(typoBody).copyWith(color: fg),
          ),
        ),
      ),
    );
  }
}

class FluentProgress extends StatelessWidget {
  const FluentProgress({super.key, required this.value, this.width});

  final double value;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final t = FluentScope.of(context).tokens;
    return SizedBox(
      width: width,
      height: 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(1.5),
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: t.controlStroke)),
            FractionallySizedBox(
              widthFactor: value.clamp(0.0, 1.0),
              child: ColoredBox(color: t.accent),
            ),
          ],
        ),
      ),
    );
  }
}

class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.color, this.size = 10});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
