import 'package:flutter/material.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/theme/tokens/ournego_spacing_tokens.dart';
import 'package:ournego/shared/widgets/ournego_brick_group.dart';

/// Uppercase caption above a group, like the sections of the settings dialog.
class DebugSectionCaption extends StatelessWidget {
  const DebugSectionCaption(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OurnegoSpacingTokens.xs,
        OurnegoSpacingTokens.md,
        OurnegoSpacingTokens.xs,
        OurnegoSpacingTokens.xs,
      ),
      child: Text(
        label.toUpperCase(),
        style: OurnegoTextStyles.caption.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
        ),
      ),
    );
  }
}

/// Short explanation under a caption or a screen title.
class DebugDescription extends StatelessWidget {
  const DebugDescription(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OurnegoSpacingTokens.xs,
        vertical: OurnegoSpacingTokens.xs,
      ),
      child: Text(
        text,
        style: OurnegoTextStyles.bodyCompact.copyWith(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}

/// A single-choice group of an enum: label, description and a check on the
/// selected value. Keys are `<keyPrefix>-<value.name>`.
class DebugChoiceGroup<T extends Enum> extends StatelessWidget {
  const DebugChoiceGroup({
    super.key,
    required this.values,
    required this.selected,
    required this.keyPrefix,
    required this.label,
    required this.description,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String keyPrefix;
  final String Function(T value) label;
  final String Function(T value) description;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return OurnegoBrickGroup(
      bricks: [
        for (final value in values)
          OurnegoBrick(
            key: ValueKey('$keyPrefix-${value.name}'),
            label: label(value),
            subtitle: description(value),
            selected: value == selected,
            onTap: () => onSelected(value),
          ),
      ],
    );
  }
}

/// A screen of the debug panel: title bar and a scrolling body.
class DebugSubmenuScreen extends StatelessWidget {
  const DebugSubmenuScreen({
    super.key,
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            OurnegoSpacingTokens.sm,
            0,
            OurnegoSpacingTokens.sm,
            OurnegoSpacingTokens.lg,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Opens [child] as a submenu of the panel.
Future<void> openDebugSubmenu(
  BuildContext context, {
  required String title,
  required Widget child,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => DebugSubmenuScreen(title: title, child: child),
    ),
  );
}
