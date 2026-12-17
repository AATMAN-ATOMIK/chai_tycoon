import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_gold_coin_icon.dart';
import 'chai_preview.dart';

/// Visual variant for [ChaiChunkyButton].
enum ChaiButtonTone {
  saffron,
  purple,
  disabled,
  maxedGreen,
  outlined,
}

/// Tactile 3D arcade button matching Paper's chunky bordered controls
/// (`TAP TO BREW`, `OPEN FRANCHISE`, `BUY`, `NEED MORE`, `MAX`, `Watch Ad`, `Claim`).
class ChaiChunkyButton extends StatefulWidget {
  const ChaiChunkyButton({
    required this.child,
    this.onPressed,
    this.tone = ChaiButtonTone.saffron,
    this.height = 52,
    this.width,
    this.borderRadius = 16,
    this.shadowDepth = 3.5,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
    super.key,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final ChaiButtonTone tone;
  final double height;
  final double? width;
  final double borderRadius;
  final double shadowDepth;
  final EdgeInsetsGeometry padding;

  @override
  State<ChaiChunkyButton> createState() => _ChaiChunkyButtonState();
}

class _ChaiChunkyButtonState extends State<ChaiChunkyButton> {
  bool _pressed = false;

  bool get _isInteractive =>
      widget.onPressed != null &&
      widget.tone != ChaiButtonTone.disabled &&
      widget.tone != ChaiButtonTone.maxedGreen;

  @override
  Widget build(BuildContext context) {
    final style = _resolveStyle(widget.tone);
    final activeDepth = style.hasLip
        ? (_pressed && _isInteractive ? 1.0 : widget.shadowDepth)
        : 0.0;
    final pressOffset =
        style.hasLip && _pressed && _isInteractive ? widget.shadowDepth - 1.0 : 0.0;

    return GestureDetector(
      onTapDown: _isInteractive ? (_) => setState(() => _pressed = true) : null,
      onTapUp: _isInteractive
          ? (_) {
              setState(() => _pressed = false);
              widget.onPressed?.call();
            }
          : null,
      onTapCancel:
          _isInteractive ? () => setState(() => _pressed = false) : null,
      child: SizedBox(
        width: widget.width,
        height: widget.height + (style.hasLip ? widget.shadowDepth : 0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 70),
          curve: Curves.easeOut,
          margin: EdgeInsets.only(
            top: pressOffset,
            bottom: style.hasLip ? (widget.shadowDepth - pressOffset) : 0,
          ),
          padding: widget.padding,
          decoration: BoxDecoration(
            color: style.background,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(color: style.border, width: 1.5),
            boxShadow: activeDepth > 0
                ? [
                    BoxShadow(
                      color: style.shadow,
                      offset: Offset(0, activeDepth),
                      blurRadius: 0,
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: widget.child,
        ),
      ),
    );
  }

  _ButtonPalette _resolveStyle(ChaiButtonTone tone) {
    return switch (tone) {
      ChaiButtonTone.saffron => const _ButtonPalette(
          background: AppColors.saffron,
          border: AppColors.saffronBorder,
          shadow: AppColors.saffronShadow,
          hasLip: true,
        ),
      ChaiButtonTone.purple => const _ButtonPalette(
          background: AppColors.purple,
          border: AppColors.purpleBorder,
          shadow: AppColors.purpleShadow,
          hasLip: true,
        ),
      ChaiButtonTone.disabled => const _ButtonPalette(
          background: AppColors.disabledBg,
          border: AppColors.disabledBorder,
          shadow: Colors.transparent,
          hasLip: false,
        ),
      ChaiButtonTone.maxedGreen => const _ButtonPalette(
          background: AppColors.softGreenBg,
          border: AppColors.softGreenBorder,
          shadow: Colors.transparent,
          hasLip: false,
        ),
      ChaiButtonTone.outlined => const _ButtonPalette(
          background: AppColors.ivoryCard,
          border: AppColors.warmBorder,
          shadow: Colors.transparent,
          hasLip: false,
        ),
    };
  }
}

final class _ButtonPalette {
  const _ButtonPalette({
    required this.background,
    required this.border,
    required this.shadow,
    required this.hasLip,
  });

  final Color background;
  final Color border;
  final Color shadow;
  final bool hasLip;
}

@ChaiPreview(name: 'Chunky Buttons - All Tones', group: 'Buttons')
Widget chaiChunkyButtonPreview() {
  return SizedBox(
    width: 320,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChaiChunkyButton(
          onPressed: () {},
          height: 50,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.local_cafe_rounded, color: AppColors.deepBrown),
              SizedBox(width: 10),
              Text(
                'TAP TO BREW',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepBrown,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ChaiChunkyButton(
          onPressed: () {},
          tone: ChaiButtonTone.purple,
          height: 48,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.play_arrow_rounded, color: AppColors.cream),
              SizedBox(width: 8),
              Text(
                'Watch Ad - Claim 2x (4.8M)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            ChaiChunkyButton(
              onPressed: () {},
              width: 96,
              height: 46,
              borderRadius: 12,
              shadowDepth: 2.5,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'BUY',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: AppColors.deepBrown,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ChaiGoldCoinIcon(size: 14),
                      SizedBox(width: 4),
                      Text(
                        '1.2K',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.deepBrown,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const ChaiChunkyButton(
              tone: ChaiButtonTone.disabled,
              width: 96,
              height: 46,
              borderRadius: 12,
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'NEED MORE',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: AppColors.disabledText,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ChaiGoldCoinIcon(size: 14, opacity: 0.58),
                      SizedBox(width: 4),
                      Text(
                        '18.6M',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.disabledText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const ChaiChunkyButton(
              tone: ChaiButtonTone.maxedGreen,
              width: 96,
              height: 46,
              borderRadius: 12,
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 14,
                        color: AppColors.positiveGreen,
                      ),
                      SizedBox(width: 3),
                      Text(
                        'MAX',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.positiveGreen,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'FULLY UPGRADED',
                    style: TextStyle(
                      fontSize: 7.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.positiveGreen,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ChaiChunkyButton(
          onPressed: () {},
          tone: ChaiButtonTone.outlined,
          height: 38,
          borderRadius: 12,
          child: const Text(
            'Claim 2.4M',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.deepBrown,
            ),
          ),
        ),
      ],
    ),
  );
}
