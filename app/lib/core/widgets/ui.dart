import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Big, bold, left-aligned page title (Uber style) with optional subtitle.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sub = subtitle;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        AppSpace.sm,
        AppSpace.page,
        AppSpace.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.headlineLarge),
          if (sub != null) ...[
            const SizedBox(height: AppSpace.sm),
            Text(
              sub,
              style: text.bodyLarge?.copyWith(color: AppColors.inkSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

/// Label above an input (always visible, unlike a floating label), with a
/// `*` for required fields.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.child,
    this.required = false,
  });

  final String label;
  final Widget child;
  final bool required;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(required ? '$label*' : label, style: style),
        const SizedBox(height: AppSpace.sm),
        child,
      ],
    );
  }
}

/// "NG | +234" shown inside phone fields (Nigeria only for now). Use as
/// `InputDecoration.prefixIcon`.
class PhonePrefix extends StatelessWidget {
  const PhonePrefix({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(left: AppSpace.lg, right: AppSpace.md),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'NG',
            style: text.bodyLarge?.copyWith(color: AppColors.inkSecondary),
          ),
          const SizedBox(width: AppSpace.md),
          Container(width: 1, height: 24, color: AppColors.fieldBorder),
          const SizedBox(width: AppSpace.md),
          Text('+234', style: text.bodyLarge),
        ],
      ),
    );
  }
}

/// Small "NB:" note under a form section.
class NoteText extends StatelessWidget {
  const NoteText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: Theme.of(context).textTheme.bodyMedium);
}

/// Grey rounded card grouping related rows (customer, items, totals), with
/// thin dividers between them — the invoice editor's building block.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.fill,
      borderRadius: BorderRadius.circular(AppRadius.tile),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Divider(
                indent: AppSpace.lg,
                endIndent: AppSpace.lg,
                color: AppColors.fillStrong,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// A label/value line inside a [GroupCard] (Subtotal, Total…).
class AmountRow extends StatelessWidget {
  const AmountRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasis = false,
  });

  final String label;
  final String value;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final style = emphasis ? text.titleMedium : text.bodyLarge;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.md,
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(
            value,
            style: style?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Section title inside a page.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.md),
    child: Text(title, style: Theme.of(context).textTheme.titleLarge),
  );
}

/// Solid black icon on a grey rounded square — the only place icons
/// appear in lists and shortcuts.
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    this.icon,
    this.letter,
    this.size = 48,
    this.background = AppColors.fill,
    this.foreground = AppColors.ink,
  }) : assert(icon != null || letter != null);

  final IconData? icon;

  /// Shown instead of an icon (e.g. a product's first letter).
  final String? letter;
  final double size;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final iconData = icon;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(
          size >= 64 ? AppRadius.sheet : AppRadius.tile,
        ),
      ),
      child: iconData != null
          ? Icon(
              iconData,
              size: size * 0.5,
              fill: 1,
              weight: 500,
              color: foreground,
            )
          : Text(
              letter!.toUpperCase(),
              style: TextStyle(
                fontFamily: AppTheme.font,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.38,
                color: foreground,
              ),
            ),
    );
  }
}

/// Primary action pinned to the bottom of the screen, in thumb reach.
/// Use as `Scaffold.bottomNavigationBar`.
class BottomAction extends StatelessWidget {
  const BottomAction({super.key, required this.child, this.above});

  final Widget child;

  /// Optional content above the button (e.g. a total).
  final Widget? above;

  @override
  Widget build(BuildContext context) {
    final extra = above;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.page,
          AppSpace.md,
          AppSpace.page,
          AppSpace.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (extra != null) ...[extra, const SizedBox(height: AppSpace.md)],
            child,
          ],
        ),
      ),
    );
  }
}

/// Small white spinner sized for a button label.
class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key, this.color = AppColors.white});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 22,
    child: CircularProgressIndicator(strokeWidth: 2.5, color: color),
  );
}
