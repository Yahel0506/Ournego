import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_colors.dart';
import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_spacing_tokens.dart';
import 'package:ournego/shared/widgets/buttons/buttons.dart';
import 'package:ournego/shared/widgets/ournego_dialog_surface.dart';

/// Whether an operation worked; picks the icon and its color.
enum OurnegoResultKind { success, error }

/// Tells the person what just happened: a big animated mark (check or cross),
/// a title, an explanation and one button to continue.
class OurnegoResultDialog extends StatelessWidget {
  const OurnegoResultDialog({
    super.key,
    required this.kind,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.actionKey,
  });

  final OurnegoResultKind kind;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final Key? actionKey;

  @override
  Widget build(BuildContext context) {
    final isSuccess = kind == OurnegoResultKind.success;
    final color = isSuccess ? OurnegoColors.success : OurnegoColors.error;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340, maxHeight: 460),
        child: Material(
          type: MaterialType.transparency,
          child: OurnegoDialogSurface(
            customHorizontalPadding: OurnegoSpacingTokens.sm,
            customVerticalPadding: OurnegoSpacingTokens.md,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: OurnegoSpacingTokens.xs),
                Center(
                  child: _ResultMark(
                    key: ValueKey('result-mark-${kind.name}'),
                    color: color,
                    icon: isSuccess
                        ? Icons.check_rounded
                        : Icons.priority_high_rounded,
                  ),
                ),
                const SizedBox(height: OurnegoSpacingTokens.md),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: OurnegoSpacingTokens.xs,
                  ),
                  child: Text(
                    title,
                    style: OurnegoTextStyles.title,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: OurnegoSpacingTokens.xs),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: OurnegoSpacingTokens.xs,
                    ),
                    child: Text(
                      message,
                      style: OurnegoTextStyles.bodyCompact,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(height: OurnegoSpacingTokens.md),
                OurnegoButton.primary(
                  key: actionKey,
                  size: OurnegoButtonSize.compact,
                  expanded: true,
                  label: actionLabel,
                  onPressed: onAction,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A circle that pops in with a small bounce, so the result is visible at a
/// glance and not only readable.
class _ResultMark extends StatelessWidget {
  const _ResultMark({super.key, required this.color, required this.icon});

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: reduceMotion ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 550),
      curve: Curves.elasticOut,
      builder: (context, value, child) =>
          Transform.scale(scale: value, child: child),
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.16),
          border: Border.all(color: color, width: 2),
        ),
        child: Icon(icon, color: color, size: 40),
      ),
    );
  }
}
