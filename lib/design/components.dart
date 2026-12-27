import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../core/tokens.dart';
import 'icons.dart';
import 'theme.dart';

bool _reducedMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Returns a human-formatted time honoring the platform 12/24-hour setting.
String formatLifeTime(BuildContext context, int hour, int minute) {
  final use24 = MediaQuery.maybeAlwaysUse24HourFormatOf(context) ?? false;
  final lang = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
  final dt = DateTime(2000, 1, 1, hour, minute);
  final pattern = use24 ? 'HH:mm' : 'h:mm a';
  return DateFormat(pattern, lang).format(dt);
}

/// Optional debug overlay rendering an 8 dp reference grid and hit-target hint.
class LifeGridOverlay extends StatelessWidget {
  const LifeGridOverlay({
    super.key,
    required this.child,
    this.showGrid = false,
    this.step = 8.0,
  });

  final Widget child;
  final bool showGrid;
  final double step;

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode || !showGrid) return child;
    return Stack(
      children: [
        child,
        IgnorePointer(
          child: CustomPaint(
            size: Size.infinite,
            painter: _GridPainter(step: step),
          ),
        ),
      ],
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter({required this.step});
  final double step;

  @override
  void paint(Canvas canvas, Size size) {
    final minor = Paint()
      ..color = const Color(0x18e05a47)
      ..strokeWidth = 0.5;
    final major = Paint()
      ..color = const Color(0x38e05a47)
      ..strokeWidth = 1.0;
    for (var x = 0.0, i = 0; x <= size.width; x += step, i++) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        i % 2 == 0 ? major : minor,
      );
    }
    for (var y = 0.0, i = 0; y <= size.height; y += step, i++) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        i % 2 == 0 ? major : minor,
      );
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.step != step;
}

/// Core interactive primitive replacing Material `InkWell`.
/// Handles mouse hover, keyboard focus ring, Enter/Space activation,
/// press highlight, cancellation, and unified semantics.
class LifePressable extends StatefulWidget {
  const LifePressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius,
    this.backgroundColor,
    this.highlightColor,
    this.shape,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.semanticButton = true,
    this.semanticSelected,
    this.semanticChecked,
    this.semanticToggled,
    this.inMutuallyExclusiveGroup,
    this.excludeFromSemantics = false,
    this.clipBehavior = Clip.none,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final Color? highlightColor;
  final ShapeBorder? shape;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? semanticLabel;
  final bool semanticButton;
  final bool? semanticSelected;
  final bool? semanticChecked;
  final bool? semanticToggled;
  final bool? inMutuallyExclusiveGroup;
  final bool excludeFromSemantics;
  final Clip clipBehavior;

  @override
  State<LifePressable> createState() => _LifePressableState();
}

class _LifePressableState extends State<LifePressable> {
  bool _focused = false;
  bool _hovered = false;
  bool _pressed = false;

  bool get _enabled => widget.onTap != null || widget.onLongPress != null;

  void _activate() {
    if (widget.onTap != null) widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final theme = LifeTheme.of(context);
    final colors = theme.palette;
    final radius = widget.borderRadius ?? BorderRadius.circular(AppRadius.sm);
    final highlight =
        widget.highlightColor ?? colors.primary.withValues(alpha: 0.08);
    final bg = widget.backgroundColor;

    Color? overlay;
    if (_enabled) {
      if (_pressed) {
        overlay = highlight.withValues(
          alpha: (highlight.a * 1.4).clamp(0.0, 0.24),
        );
      } else if (_hovered) {
        overlay = highlight;
      }
    }

    Decoration decoration = widget.shape != null
        ? ShapeDecoration(color: bg, shape: widget.shape!)
        : BoxDecoration(color: bg, borderRadius: radius);

    Widget content = AnimatedScale(
      scale: (_enabled && _pressed && !_reducedMotion(context)) ? 0.975 : 1.0,
      duration: _reducedMotion(context) ? Duration.zero : theme.pressDuration,
      curve: Curves.easeOut,
      child: AnimatedContainer(
        duration: _reducedMotion(context) ? Duration.zero : theme.pressDuration,
        curve: Curves.easeOut,
        decoration: decoration,
        clipBehavior: widget.clipBehavior,
        foregroundDecoration: _focused && _enabled
            ? BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: colors.primary, width: 2),
              )
            : overlay != null
            ? (widget.shape != null
                  ? ShapeDecoration(color: overlay, shape: widget.shape!)
                  : BoxDecoration(color: overlay, borderRadius: radius))
            : null,
        child: widget.child,
      ),
    );

    if (widget.onTap != null || widget.onLongPress != null) {
      content = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: content,
      );
    }

    content = FocusableActionDetector(
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      enabled: _enabled,
      mouseCursor: _enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onShowFocusHighlight: (v) {
        if (_focused != v) setState(() => _focused = v);
      },
      onShowHoverHighlight: (v) {
        if (_hovered != v) setState(() => _hovered = v);
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _activate();
            return null;
          },
        ),
        ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
          onInvoke: (_) {
            _activate();
            return null;
          },
        ),
      },
      child: content,
    );

    if (widget.excludeFromSemantics) return content;

    if (widget.semanticLabel != null) {
      return Semantics(
        label: widget.semanticLabel,
        button: widget.semanticButton,
        enabled: _enabled,
        selected: widget.semanticSelected,
        checked: widget.semanticChecked,
        toggled: widget.semanticToggled,
        inMutuallyExclusiveGroup: widget.inMutuallyExclusiveGroup,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        container: true,
        excludeSemantics: true,
        child: content,
      );
    }

    return MergeSemantics(
      child: Semantics(
        button: widget.semanticButton,
        enabled: _enabled,
        selected: widget.semanticSelected,
        checked: widget.semanticChecked,
        toggled: widget.semanticToggled,
        inMutuallyExclusiveGroup: widget.inMutuallyExclusiveGroup,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        container: true,
        child: content,
      ),
    );
  }
}

enum LifeButtonKind { primary, secondary, text }

/// Branded button with 48/52 min target, keyboard activation, and focus ring.
class LifeButton extends StatelessWidget {
  const LifeButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = LifeButtonKind.primary,
    this.destructive = false,
    this.icon,
    this.minHeight,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final LifeButtonKind kind;
  final bool destructive;
  final LifeIconId? icon;
  final double? minHeight;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    final enabled = onPressed != null;

    final Color bg;
    final Color fg;
    BorderSide? side;

    switch (kind) {
      case LifeButtonKind.primary:
        bg = !enabled
            ? colors.outlineVariant
            : destructive
            ? colors.error
            : colors.primary;
        fg = !enabled
            ? colors.onSurfaceVariant
            : destructive
            ? colors.onError
            : colors.onPrimary;
      case LifeButtonKind.secondary:
        bg = const Color(0x00000000);
        fg = !enabled
            ? colors.onSurfaceVariant
            : destructive
            ? colors.error
            : colors.primary;
        side = BorderSide(
          color: !enabled
              ? colors.outlineVariant
              : destructive
              ? colors.error
              : colors.primary,
        );
      case LifeButtonKind.text:
        bg = const Color(0x00000000);
        fg = !enabled
            ? colors.onSurfaceVariant
            : destructive
            ? colors.error
            : colors.primary;
    }

    final radius = BorderRadius.circular(AppRadius.sm);
    final h = minHeight ?? (kind == LifeButtonKind.text ? 48.0 : 52.0);

    Widget content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          LifeIcon(icon!, size: 18, color: fg),
          const SizedBox(width: AppSpace.sm),
        ],
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: LifeTextStyles.fallbackFamilies,
              fontSize: kind == LifeButtonKind.primary ? 15 : AppType.bodySmall,
              fontWeight: kind == LifeButtonKind.primary
                  ? FontWeight.w800
                  : FontWeight.w700,
              color: fg,
            ),
          ),
        ),
      ],
    );

    return LifePressable(
      onTap: onPressed,
      borderRadius: radius,
      backgroundColor: bg,
      highlightColor: fg.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: side ?? BorderSide.none,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: 48, minHeight: h),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: kind == LifeButtonKind.text ? 12 : 16,
            vertical: 10,
          ),
          child: Center(
            widthFactor: expand ? null : 1,
            heightFactor: 1,
            child: content,
          ),
        ),
      ),
    );
  }
}

enum LifeIconButtonKind { plain, outlined, filled }

/// Icon action with a guaranteed 48×48 touch target and semantic tooltip.
class LifeIconButton extends StatelessWidget {
  const LifeIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.color,
    this.backgroundColor,
    this.borderColor,
    this.kind = LifeIconButtonKind.plain,
    this.size = 24,
  });

  final LifeIconId icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? color;
  final Color? backgroundColor;
  final Color? borderColor;
  final LifeIconButtonKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    final enabled = onPressed != null;

    final Color bg =
        backgroundColor ??
        switch (kind) {
          LifeIconButtonKind.filled =>
            enabled ? colors.primary : colors.outlineVariant,
          LifeIconButtonKind.outlined => const Color(0x00000000),
          LifeIconButtonKind.plain => const Color(0x00000000),
        };
    final Color fg =
        color ??
        switch (kind) {
          LifeIconButtonKind.filled =>
            enabled ? colors.onPrimary : colors.onSurfaceVariant,
          _ => enabled ? colors.onSurface : colors.onSurfaceVariant,
        };
    final BorderSide side = kind == LifeIconButtonKind.outlined
        ? BorderSide(color: borderColor ?? colors.outlineVariant)
        : BorderSide.none;

    final radius = BorderRadius.circular(24);
    return LifePressable(
      onTap: onPressed,
      semanticLabel: tooltip,
      borderRadius: radius,
      backgroundColor: bg,
      highlightColor: fg.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(borderRadius: radius, side: side),
      child: SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: LifeIcon(icon, size: size, color: fg),
        ),
      ),
    );
  }
}

/// Directional back button with 48×48 touch target.
class LifeBackButton extends StatelessWidget {
  const LifeBackButton({super.key, this.onPressed, this.tooltip});

  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => LifeIconButton(
    icon: LifeIconId.chevronLeft,
    tooltip: tooltip ?? 'Back',
    onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
  );
}

/// Accessible checkbox control replacing Material `Checkbox`.
class LifeCheck extends StatelessWidget {
  const LifeCheck({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    final enabled = onChanged != null;
    final radius = BorderRadius.circular(6);
    return LifePressable(
      onTap: enabled ? () => onChanged!(!value) : null,
      semanticButton: false,
      semanticChecked: value,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: AnimatedContainer(
            duration: _reducedMotion(context)
                ? Duration.zero
                : const Duration(milliseconds: 160),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: value ? colors.primary : const Color(0x00000000),
              borderRadius: radius,
              border: Border.all(
                color: value
                    ? colors.primary
                    : enabled
                    ? colors.outline
                    : colors.outlineVariant,
                width: 1.8,
              ),
            ),
            child: value
                ? Center(
                    child: LifeIcon(
                      LifeIconId.check,
                      size: 16,
                      color: colors.onPrimary,
                      strokeWidth: 2.2,
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

/// Checkbox paired with a full-width tappable row replacing `CheckboxListTile`.
class LifeCheckboxRow extends StatelessWidget {
  const LifeCheckboxRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.contentPadding = const EdgeInsets.symmetric(vertical: 4),
  });

  final Widget title;
  final Widget? subtitle;
  final bool value;
  final ValueChanged<bool?>? onChanged;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    return LifePressable(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      semanticButton: false,
      semanticChecked: value,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: contentPadding,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DefaultTextStyle.merge(
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: LifeTextStyles.fallbackFamilies,
                        fontSize: AppType.body,
                        color: colors.onSurface,
                      ),
                      child: title,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      DefaultTextStyle.merge(
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: LifeTextStyles.fallbackFamilies,
                          fontSize: AppType.label,
                          color: colors.onSurfaceVariant,
                        ),
                        child: subtitle!,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ExcludeSemantics(
                child: IgnorePointer(
                  child: LifeCheck(value: value, onChanged: onChanged),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hairline horizontal divider.
class LifeDivider extends StatelessWidget {
  const LifeDivider({super.key, this.height = 1, this.color});

  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Center(
      child: Container(
        height: 1,
        color: color ?? LifeTheme.of(context).palette.outlineVariant,
      ),
    ),
  );
}

/// Circular avatar replacing Material `CircleAvatar`.
class LifeAvatar extends StatelessWidget {
  const LifeAvatar({
    super.key,
    required this.child,
    this.radius = 20,
    this.backgroundColor,
  });

  final Widget child;
  final double radius;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) => Container(
    width: radius * 2,
    height: radius * 2,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: backgroundColor ?? LifeTheme.of(context).palette.primaryContainer,
    ),
    alignment: Alignment.center,
    child: child,
  );
}

/// Quiet non-Material chip / badge.
class LifeChip extends StatelessWidget {
  const LifeChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final LifeIconId? icon;

  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    final radius = BorderRadius.circular(AppRadius.sm);
    final bg = selected ? colors.primaryContainer : colors.surface;
    final fg = selected ? colors.onPrimaryContainer : colors.onSurface;
    final border = selected ? colors.primary : colors.outlineVariant;

    final inner = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            LifeIcon(icon!, size: 16, color: fg),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: LifeTextStyles.fallbackFamilies,
                fontSize: AppType.bodySmall,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: radius,
          border: Border.all(color: border),
        ),
        child: inner,
      );
    }

    return LifePressable(
      onTap: onTap,
      semanticSelected: selected,
      borderRadius: radius,
      backgroundColor: bg,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Center(widthFactor: 1, heightFactor: 1, child: inner),
      ),
    );
  }
}

/// Linear progress bar with accessible label and value.
class LifeProgress extends StatelessWidget {
  const LifeProgress({
    super.key,
    this.value,
    this.color,
    this.trackColor,
    this.height = 4,
    this.semanticLabel,
  });

  final double? value;
  final Color? color;
  final Color? trackColor;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    final clamped = (value ?? 0.35).clamp(0.0, 1.0);
    final fill = color ?? colors.primary;
    final track = trackColor ?? colors.primaryContainer;

    return Semantics(
      label: semanticLabel,
      value: value == null ? null : '${(clamped * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.xs),
        child: SizedBox(
          height: height,
          child: ColoredBox(
            color: track,
            child: LayoutBuilder(
              builder: (_, box) => Align(
                alignment: AlignmentDirectional.centerStart,
                child: AnimatedContainer(
                  duration: _reducedMotion(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  width: box.maxWidth * clamped,
                  height: height,
                  color: fill,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Open list row replacing Material `ListTile`.
class LifeRow extends StatelessWidget {
  const LifeRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.selectedColor,
    this.contentPadding = const EdgeInsets.symmetric(vertical: 8),
    this.minHeight = 48,
    this.borderRadius,
  });

  final Widget? leading;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final Color? selectedColor;
  final EdgeInsetsGeometry contentPadding;
  final double minHeight;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    final radius = borderRadius ?? BorderRadius.circular(AppRadius.md);
    final bg = selected
        ? (selectedColor ?? colors.primaryContainer)
        : const Color(0x00000000);

    final rowContent = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: contentPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DefaultTextStyle.merge(
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: LifeTextStyles.fallbackFamilies,
                      fontSize: AppType.body,
                      color: colors.onSurface,
                    ),
                    child: title,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    DefaultTextStyle.merge(
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: LifeTextStyles.fallbackFamilies,
                        fontSize: AppType.label,
                        color: colors.onSurfaceVariant,
                      ),
                      child: subtitle!,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );

    if (onTap == null && onLongPress == null) {
      return DecoratedBox(
        decoration: BoxDecoration(color: bg, borderRadius: radius),
        child: rowContent,
      );
    }

    return LifePressable(
      onTap: onTap,
      onLongPress: onLongPress,
      semanticSelected: selected,
      borderRadius: radius,
      backgroundColor: bg,
      child: rowContent,
    );
  }
}

/// Branded accessible switch control replacing Material `Switch`.
/// M3-grade 52×32 track with ON check mark so state is never color-only.
class LifeSwitch extends StatelessWidget {
  const LifeSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = LifeTheme.of(context);
    final colors = theme.palette;
    final enabled = onChanged != null;
    final trackColor = value
        ? (enabled ? colors.primary : colors.primary.withValues(alpha: 0.45))
        : colors.surface;
    final borderColor = value
        ? const Color(0x00000000)
        : (enabled ? colors.outline : colors.outlineVariant);
    final duration = _reducedMotion(context)
        ? Duration.zero
        : theme.stateDuration;

    return LifePressable(
      onTap: enabled ? () => onChanged!(!value) : null,
      semanticButton: false,
      semanticToggled: value,
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        width: 56,
        height: 48,
        child: Center(
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOut,
            width: 52,
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: trackColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor, width: 2),
            ),
            child: AnimatedAlign(
              duration: duration,
              curve: Curves.easeOut,
              alignment: value
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeOut,
                width: value ? 24 : 16,
                height: value ? 24 : 16,
                decoration: BoxDecoration(
                  color: value ? colors.onPrimary : colors.outline,
                  shape: BoxShape.circle,
                ),
                child: value
                    ? Center(
                        child: LifeIcon(
                          LifeIconId.check,
                          size: 14,
                          color: colors.primary,
                          strokeWidth: 2.5,
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Switch paired with a full-width tappable label row replacing `SwitchListTile`.
class LifeSwitchRow extends StatelessWidget {
  const LifeSwitchRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.contentPadding = const EdgeInsets.symmetric(vertical: 4),
  });

  final Widget title;
  final Widget? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    return LifePressable(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      semanticButton: false,
      semanticToggled: value,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: contentPadding,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DefaultTextStyle.merge(
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: LifeTextStyles.fallbackFamilies,
                        fontSize: AppType.body,
                        color: colors.onSurface,
                      ),
                      child: title,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      DefaultTextStyle.merge(
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: LifeTextStyles.fallbackFamilies,
                          fontSize: AppType.label,
                          color: colors.onSurfaceVariant,
                        ),
                        child: subtitle!,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ExcludeSemantics(
                child: IgnorePointer(
                  child: LifeSwitch(value: value, onChanged: onChanged),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Platform-aware text input built directly on `EditableText`.
/// Replaces Material `TextField` / `TextFormField`.
class LifeField extends StatefulWidget {
  const LifeField({
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.label,
    this.hintText,
    this.errorText,
    this.helperText,
    this.prefixIcon,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.obscureText = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.enableIMEPersonalizedLearning = true,
    this.readOnly = false,
    this.enabled = true,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.textDirection,
  });

  final TextEditingController? controller;
  final String? initialValue;
  final FocusNode? focusNode;
  final String? label;
  final String? hintText;
  final String? errorText;
  final String? helperText;
  final LifeIconId? prefixIcon;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final bool obscureText;
  final bool autocorrect;
  final bool enableSuggestions;
  final bool enableIMEPersonalizedLearning;
  final bool readOnly;
  final bool enabled;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final TextDirection? textDirection;

  @override
  State<LifeField> createState() => _LifeFieldState();
}

class _LifeFieldState extends State<LifeField> {
  TextEditingController? _internalController;
  FocusNode? _internalFocus;
  bool _focused = false;

  TextEditingController get _controller =>
      widget.controller ??
      (_internalController ??= TextEditingController(
        text: widget.initialValue ?? '',
      ));

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
    _controller.addListener(_onTextChange);
  }

  @override
  void didUpdateWidget(LifeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocus)?.removeListener(_onFocusChange);
      _focusNode.addListener(_onFocusChange);
    }
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _internalController)?.removeListener(
        _onTextChange,
      );
      _controller.addListener(_onTextChange);
    }
  }

  void _onFocusChange() {
    if (mounted && _focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  void _onTextChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _controller.removeListener(_onTextChange);
    _internalController?.dispose();
    _internalFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = LifeTheme.of(context);
    final colors = theme.palette;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final borderColor = hasError
        ? colors.error
        : _focused
        ? colors.primary
        : colors.outlineVariant;
    final borderWidth = (_focused || hasError) ? 2.0 : 1.0;

    final formatters = <TextInputFormatter>[
      if (widget.maxLength != null)
        LengthLimitingTextInputFormatter(widget.maxLength),
    ];

    final style = theme.text.bodyLarge.copyWith(
      color: widget.enabled ? colors.onSurface : colors.onSurfaceVariant,
    );

    final field = EditableText(
      controller: _controller,
      focusNode: _focusNode,
      style: style,
      cursorColor: colors.primary,
      backgroundCursorColor: colors.primaryContainer,
      selectionColor: colors.primary.withValues(alpha: 0.25),
      autofocus: widget.autofocus,
      obscureText: widget.obscureText,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.enableSuggestions,
      enableIMEPersonalizedLearning: widget.enableIMEPersonalizedLearning,
      readOnly: widget.readOnly || !widget.enabled,
      maxLines: widget.obscureText ? 1 : widget.maxLines,
      minLines: widget.minLines,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      textDirection: widget.textDirection,
      inputFormatters: formatters,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: theme.text.labelLarge.copyWith(
              color: hasError ? colors.error : colors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
        ],
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? () => _focusNode.requestFocus() : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: borderColor, width: borderWidth),
              boxShadow: _focused
                  ? [
                      BoxShadow(
                        color: (hasError ? colors.error : colors.primary)
                            .withValues(alpha: 0.14),
                        spreadRadius: 3,
                        blurRadius: 0,
                      ),
                    ]
                  : null,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  crossAxisAlignment: widget.maxLines == 1
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    if (widget.prefixIcon != null) ...[
                      LifeIcon(
                        widget.prefixIcon!,
                        size: 20,
                        color: hasError
                            ? colors.error
                            : _focused
                            ? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Stack(
                        alignment: AlignmentDirectional.centerStart,
                        children: [
                          if (_controller.text.isEmpty &&
                              widget.hintText != null)
                            IgnorePointer(
                              child: Text(
                                widget.hintText!,
                                style: style.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          field,
                        ],
                      ),
                    ),
                    if (widget.suffix != null) ...[
                      const SizedBox(width: 8),
                      widget.suffix!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        if (hasError ||
            widget.helperText != null ||
            widget.maxLength != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              if (hasError) ...[
                LifeIcon(LifeIconId.error, size: 15, color: colors.error),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  hasError ? widget.errorText! : (widget.helperText ?? ''),
                  style: theme.text.bodySmall.copyWith(
                    color: hasError ? colors.error : colors.onSurfaceVariant,
                    fontWeight: hasError ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              if (widget.maxLength != null)
                Text(
                  '${_controller.text.length}/${widget.maxLength}',
                  style: theme.text.bodySmall.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Floating transient notice (replaces Material `SnackBar` / `ScaffoldMessenger`).
class LifeNoticeData {
  const LifeNoticeData({
    required this.message,
    this.actionLabel,
    this.onAction,
    this.duration = const Duration(seconds: 4),
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
}

class LifeNoticeController extends ChangeNotifier {
  LifeNoticeData? _current;
  Timer? _timer;

  LifeNoticeData? get current => _current;

  void show(LifeNoticeData notice) {
    _timer?.cancel();
    _current = notice;
    notifyListeners();
    _timer = Timer(notice.duration, clear);
  }

  void clear() {
    _timer?.cancel();
    if (_current != null) {
      _current = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class LifeNoticeScope extends InheritedWidget {
  const LifeNoticeScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final LifeNoticeController controller;

  static LifeNoticeController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LifeNoticeScope>()?.controller;

  @override
  bool updateShouldNotify(LifeNoticeScope oldWidget) =>
      oldWidget.controller != controller;
}

/// Global fallback controller so notices still work if shown outside a `LifePage`.
void showLifeNotice(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration,
}) {
  // Action notices stay longer (5s) so users have time to undo.
  final resolved =
      duration ??
      (actionLabel != null
          ? const Duration(seconds: 5)
          : const Duration(seconds: 4));
  LifeNoticeScope.maybeOf(context)?.show(
    LifeNoticeData(
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: resolved,
    ),
  );
}

void clearLifeNotices(BuildContext context) {
  LifeNoticeScope.maybeOf(context)?.clear();
}

/// Floating toast banner rendered at the bottom of a `LifePage`.
class LifeNoticeBanner extends StatelessWidget {
  const LifeNoticeBanner({
    super.key,
    required this.notice,
    required this.onDismiss,
  });

  final LifeNoticeData notice;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.noticeBackground,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          boxShadow: const [
            BoxShadow(
              color: Color(0x280d1731),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  notice.message,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: LifeTextStyles.fallbackFamilies,
                    fontSize: AppType.bodySmall,
                    color: colors.noticeForeground,
                  ),
                ),
              ),
              if (notice.actionLabel != null && notice.onAction != null) ...[
                const SizedBox(width: 8),
                LifePressable(
                  onTap: () {
                    onDismiss();
                    notice.onAction!();
                  },
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Text(
                      notice.actionLabel!,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: LifeTextStyles.fallbackFamilies,
                        fontSize: AppType.bodySmall,
                        fontWeight: FontWeight.w800,
                        color: colors.noticeAction,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Page chrome replacing Material `Scaffold`.
/// Owns safe ground color, keyboard resize, floating action slot,
/// bottom navigation bar, and transient notice overlay.
class LifePage extends StatelessWidget {
  const LifePage({
    super.key,
    required this.body,
    this.backgroundColor,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget body;
  final Color? backgroundColor;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    final notices = LifeNoticeScope.maybeOf(context);
    final bottomInset = resizeToAvoidBottomInset
        ? MediaQuery.maybeViewInsetsOf(context)?.bottom ?? 0
        : 0.0;

    return ColoredBox(
      color: backgroundColor ?? colors.ground,
      child: DefaultTextStyle(
        style: LifeTheme.of(context).text.bodyMedium,
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: bottomInset),
                      child: body,
                    ),
                  ),
                  if (floatingActionButton != null)
                    PositionedDirectional(
                      end: AppSpace.md,
                      bottom: AppSpace.md + bottomInset,
                      child: floatingActionButton!,
                    ),
                  if (notices != null)
                    Positioned(
                      left: AppSpace.md,
                      right: AppSpace.md,
                      bottom: AppSpace.md + bottomInset,
                      child: ListenableBuilder(
                        listenable: notices,
                        builder: (_, _) {
                          final current = notices.current;
                          if (current == null) return const SizedBox.shrink();
                          return LifeNoticeBanner(
                            notice: current,
                            onDismiss: notices.clear,
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            if (bottomNavigationBar != null) bottomNavigationBar!,
          ],
        ),
      ),
    );
  }
}

/// Floating primary create button replacing Material `FloatingActionButton`.
class LifeFab extends StatelessWidget {
  const LifeFab({
    super.key,
    required this.onPressed,
    required this.tooltip,
    this.icon = LifeIconId.add,
  });

  final VoidCallback onPressed;
  final String tooltip;
  final LifeIconId icon;

  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    final radius = BorderRadius.circular(AppRadius.md);
    return LifePressable(
      onTap: onPressed,
      semanticLabel: tooltip,
      borderRadius: radius,
      backgroundColor: colors.primary,
      highlightColor: colors.onPrimary.withValues(alpha: 0.14),
      shape: RoundedRectangleBorder(borderRadius: radius),
      child: SizedBox(
        width: 50,
        height: 50,
        child: Center(child: LifeIcon(icon, size: 24, color: colors.onPrimary)),
      ),
    );
  }
}

/// Modal dialog surface replacing Material `showDialog` / `AlertDialog`.
Future<T?> showLifeDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  String barrierLabel = 'Dismiss',
}) {
  final colors = LifeTheme.of(context).palette;
  final themeData = LifeTheme.of(context);
  final notices = LifeNoticeScope.maybeOf(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: barrierLabel,
    // Verified M3 scrim opacity: 32% instead of black54.
    barrierColor: colors.scrim.withValues(alpha: 0.32),
    transitionDuration: _reducedMotion(context)
        ? Duration.zero
        : const Duration(milliseconds: 200),
    pageBuilder: (ctx, _, _) => LifeTheme(
      data: themeData,
      child: notices != null
          ? LifeNoticeScope(
              controller: notices,
              child: FocusScope(child: SafeArea(child: builder(ctx))),
            )
          : FocusScope(child: SafeArea(child: builder(ctx))),
    ),
    transitionBuilder: (ctx, anim, _, child) {
      if (_reducedMotion(ctx)) return child;
      return FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: child,
      );
    },
  );
}

/// Branded dialog card replacing Material `AlertDialog`.
class LifeDialog extends StatelessWidget {
  const LifeDialog({
    super.key,
    required this.title,
    required this.content,
    this.actions = const [],
    this.insetPadding = const EdgeInsets.all(AppSpace.md),
  });

  final Widget title;
  final Widget content;
  final List<Widget> actions;
  final EdgeInsets insetPadding;

  @override
  Widget build(BuildContext context) {
    final theme = LifeTheme.of(context);
    final colors = theme.palette;
    final bottomInset = MediaQuery.maybeViewInsetsOf(context)?.bottom ?? 0;

    return Center(
      child: Padding(
        padding: insetPadding.copyWith(
          bottom: insetPadding.bottom + bottomInset,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: colors.outlineVariant),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x330d1731),
                  blurRadius: 28,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpace.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DefaultTextStyle.merge(
                      style: theme.text.headlineSmall,
                      child: Semantics(header: true, child: title),
                    ),
                    const SizedBox(height: AppSpace.md),
                    DefaultTextStyle.merge(
                      style: theme.text.bodyMedium,
                      child: content,
                    ),
                    if (actions.isNotEmpty) ...[
                      const SizedBox(height: AppSpace.md),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: AppSpace.sm,
                        runSpacing: AppSpace.sm,
                        children: actions,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet overlay replacing Material `showModalBottomSheet`.
Future<T?> showLifeSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  String barrierLabel = 'Dismiss',
}) {
  final themeData = LifeTheme.of(context);
  final colors = themeData.palette;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: barrierLabel,
    barrierColor: colors.scrim.withValues(alpha: 0.32),
    transitionDuration: _reducedMotion(context)
        ? Duration.zero
        : themeData.sheetDuration,
    pageBuilder: (ctx, _, _) => LifeTheme(
      data: themeData,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg),
            ),
            border: Border(top: BorderSide(color: colors.outlineVariant)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.sm,
                AppSpace.lg,
                AppSpace.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: AppSpace.md),
                      decoration: BoxDecoration(
                        color: colors.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  builder(ctx),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (ctx, anim, _, child) {
      if (_reducedMotion(ctx)) return child;
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    },
  );
}

/// Pure-Widgets localized calendar date picker (1900–2199).
Future<DateTime?> showLifeDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String cancelLabel = 'Cancel',
  String confirmLabel = 'OK',
}) {
  final lang = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
  var viewing = DateTime.utc(initialDate.year, initialDate.month, 1);
  var picked = DateTime.utc(
    initialDate.year,
    initialDate.month,
    initialDate.day,
  );

  return showLifeDialog<DateTime>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final theme = LifeTheme.of(ctx);
        final colors = theme.palette;
        final monthLabel = DateFormat.yMMMM(lang).format(viewing);
        final firstWeekdayOffset = (viewing.weekday - 1) % 7;
        final daysInMonth = DateTime.utc(
          viewing.year,
          viewing.month + 1,
          0,
        ).day;
        final canPrev = viewing.isAfter(
          DateTime.utc(firstDate.year, firstDate.month, 1),
        );
        final canNext = DateTime.utc(
          viewing.year,
          viewing.month + 1,
          1,
        ).isBefore(DateTime.utc(lastDate.year, lastDate.month + 1, 1));

        return LifeDialog(
          title: Text(DateFormat.yMMMEd(lang).format(picked)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  LifeIconButton(
                    icon: LifeIconId.chevronLeft,
                    tooltip: 'Previous month',
                    onPressed: canPrev
                        ? () => setState(() {
                            viewing = DateTime.utc(
                              viewing.year,
                              viewing.month - 1,
                              1,
                            );
                          })
                        : null,
                  ),
                  Expanded(
                    child: Text(
                      monthLabel,
                      textAlign: TextAlign.center,
                      style: theme.text.titleMedium,
                    ),
                  ),
                  LifeIconButton(
                    icon: LifeIconId.chevronRight,
                    tooltip: 'Next month',
                    onPressed: canNext
                        ? () => setState(() {
                            viewing = DateTime.utc(
                              viewing.year,
                              viewing.month + 1,
                              1,
                            );
                          })
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Text(
                        DateFormat.E(lang)
                            .format(DateTime.utc(2024, 1, 1 + i))
                            .characters
                            .take(2)
                            .toString(),
                        textAlign: TextAlign.center,
                        style: theme.text.bodySmall,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.xs),
              for (var week = 0; week < 6; week++)
                if (week * 7 - firstWeekdayOffset < daysInMonth)
                  Row(
                    children: [
                      for (var col = 0; col < 7; col++)
                        Expanded(
                          child: Builder(
                            builder: (_) {
                              final dayNum =
                                  week * 7 + col - firstWeekdayOffset + 1;
                              if (dayNum < 1 || dayNum > daysInMonth) {
                                return const SizedBox(height: 44);
                              }
                              final d = DateTime.utc(
                                viewing.year,
                                viewing.month,
                                dayNum,
                              );
                              final selected =
                                  d.year == picked.year &&
                                  d.month == picked.month &&
                                  d.day == picked.day;
                              final enabled =
                                  !d.isBefore(
                                    DateTime.utc(
                                      firstDate.year,
                                      firstDate.month,
                                      firstDate.day,
                                    ),
                                  ) &&
                                  !d.isAfter(
                                    DateTime.utc(
                                      lastDate.year,
                                      lastDate.month,
                                      lastDate.day,
                                    ),
                                  );
                              return LifePressable(
                                onTap: enabled
                                    ? () => setState(() => picked = d)
                                    : null,
                                semanticSelected: selected,
                                borderRadius: BorderRadius.circular(22),
                                backgroundColor: selected
                                    ? colors.primary
                                    : null,
                                child: SizedBox(
                                  height: 44,
                                  child: Center(
                                    child: Text(
                                      '$dayNum',
                                      style: TextStyle(
                                        fontFamily: 'Manrope',
                                        fontSize: AppType.bodySmall,
                                        fontWeight: selected
                                            ? FontWeight.w800
                                            : FontWeight.w500,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                        color: selected
                                            ? colors.onPrimary
                                            : enabled
                                            ? colors.onSurface
                                            : colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
            ],
          ),
          actions: [
            LifeButton(
              label: cancelLabel,
              kind: LifeButtonKind.text,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
            LifeButton(
              label: confirmLabel,
              onPressed: () => Navigator.of(ctx).pop(picked),
            ),
          ],
        );
      },
    ),
  );
}

/// Pure-Widgets time picker respecting 12/24-hour clock format.
Future<(int, int)?> showLifeTimePicker({
  required BuildContext context,
  required int initialHour,
  required int initialMinute,
  String title = 'Select time',
  String cancelLabel = 'Cancel',
  String confirmLabel = 'OK',
}) {
  var hour = initialHour.clamp(0, 23);
  var minute = initialMinute.clamp(0, 59);
  final use24 = MediaQuery.maybeAlwaysUse24HourFormatOf(context) ?? false;

  return showLifeDialog<(int, int)>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final theme = LifeTheme.of(ctx);
        final colors = theme.palette;
        Widget stepper(
          String label,
          String value,
          VoidCallback up,
          VoidCallback down,
        ) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LifeIconButton(
              icon: LifeIconId.arrowUpward,
              tooltip: '$label +',
              onPressed: up,
            ),
            Container(
              width: 72,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              alignment: Alignment.center,
              child: Text(
                value,
                style: theme.text.headlineMedium.copyWith(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            LifeIconButton(
              icon: LifeIconId.arrowDownward,
              tooltip: '$label -',
              onPressed: down,
            ),
          ],
        );

        final displayHour = use24
            ? hour.toString().padLeft(2, '0')
            : (hour % 12 == 0 ? 12 : hour % 12).toString().padLeft(2, '0');
        final displayMin = minute.toString().padLeft(2, '0');
        final isPm = hour >= 12;

        return LifeDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  stepper(
                    'Hour',
                    displayHour,
                    () => setState(() => hour = (hour + 1) % 24),
                    () => setState(() => hour = (hour + 23) % 24),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(':', style: theme.text.headlineMedium),
                  ),
                  stepper(
                    'Minute',
                    displayMin,
                    () => setState(() => minute = (minute + 5) % 60),
                    () => setState(() => minute = (minute + 55) % 60),
                  ),
                ],
              ),
              if (!use24) ...[
                const SizedBox(height: AppSpace.sm),
                ChoiceRow(
                  options: const ['AM', 'PM'],
                  index: isPm ? 1 : 0,
                  select: (i) => setState(() {
                    if (i == 0 && hour >= 12) hour -= 12;
                    if (i == 1 && hour < 12) hour += 12;
                  }),
                ),
              ],
            ],
          ),
          actions: [
            LifeButton(
              label: cancelLabel,
              kind: LifeButtonKind.text,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
            LifeButton(
              label: confirmLabel,
              onPressed: () => Navigator.of(ctx).pop((hour, minute)),
            ),
          ],
        );
      },
    ),
  );
}

/// Side navigation rail for wide viewports (≥600 dp), replacing `NavigationRail`.
class LifeNavigationRail extends StatelessWidget {
  const LifeNavigationRail({
    super.key,
    required this.labels,
    required this.icons,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final List<LifeIconId> icons;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: BorderDirectional(
          end: BorderSide(color: colors.outlineVariant),
        ),
      ),
      child: SizedBox(
        width: 84,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
          child: Column(
            children: [
              for (final (i, label) in labels.indexed) ...[
                LifePressable(
                  onTap: () => onSelected(i),
                  semanticSelected: i == selectedIndex,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  backgroundColor: i == selectedIndex
                      ? colors.primaryContainer
                      : null,
                  child: SizedBox(
                    width: 72,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 4,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          LifeIcon(
                            icons[i],
                            size: 22,
                            color: i == selectedIndex
                                ? colors.primary
                                : colors.onSurfaceVariant,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontFamilyFallback:
                                  LifeTextStyles.fallbackFamilies,
                              fontSize: AppType.caption,
                              fontWeight: i == selectedIndex
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: i == selectedIndex
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The rosette is decorative. Names and states always live in text.
class Rosette extends StatelessWidget {
  const Rosette({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _Mark(LifeTheme.of(context).palette.secondary),
    ),
  );
}

class _Mark extends CustomPainter {
  const _Mark(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / 32);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35;
    final petal = Path()
      ..moveTo(0, -4)
      ..quadraticBezierTo(-5, -8, 0, -15)
      ..quadraticBezierTo(5, -8, 0, -4);
    for (var i = 0; i < 8; i++) {
      canvas.drawPath(petal, pen);
      canvas.rotate(math.pi / 4);
    }
    canvas.drawCircle(Offset.zero, 2, pen..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(_Mark old) => old.color != color;
}

class AlmanacHeader extends StatelessWidget {
  const AlmanacHeader({
    super.key,
    required this.title,
    this.leading,
    this.actions = const [],
    this.subtitle,
    this.compact = false,
  });
  final String title;
  final Widget? leading, subtitle;
  final List<Widget> actions;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final text = LifeTheme.of(context).text;
    final titleStyle = compact ? text.appBarTitle : text.displayLarge;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: compact ? 48 : 56),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: AppSpace.xs),
              ] else ...[
                Rosette(size: compact ? 22 : 26),
                const SizedBox(width: AppSpace.sm + 2),
              ],
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                ),
              ),
              ...actions,
            ],
          ),
        ),
        if (subtitle != null) subtitle!,
      ],
    );
  }
}

/// Quiet uppercase section label aligned to the page margin line.
/// Pairing rule: 24dp above this label, 8dp below to its grouped card.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = LifeTheme.of(context);
    final noTrack = noTracking(theme.lang);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: Semantics(
        header: true,
        child: Text(
          noTrack ? text : text.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: LifeTextStyles.fallbackFamilies,
            fontSize: AppType.caption,
            fontWeight: FontWeight.w700,
            letterSpacing: noTrack ? 0 : 0.8,
            color: theme.palette.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class ReadingPanel extends StatelessWidget {
  const ReadingPanel({
    super.key,
    required this.child,
    this.tone,
    this.inset = AppSpace.md,
  });
  final double inset;
  final Widget child;
  final Color? tone;
  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone ?? colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: colors.isDark
            ? null
            : const [
                BoxShadow(
                  color: panelShadow,
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      child: Padding(padding: EdgeInsets.all(inset), child: child),
    );
  }
}

class ArchIcon extends StatelessWidget {
  const ArchIcon(
    this.icon, {
    super.key,
    required this.color,
    required this.background,
  });
  final LifeIconId icon;
  final Color color, background;
  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 46,
    decoration: BoxDecoration(
      color: background,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(20),
        bottom: Radius.circular(8),
      ),
    ),
    alignment: Alignment.center,
    child: LifeIcon(icon, color: color, size: 22),
  );
}

/// A single artwork asset, always bundled and readable offline. Text is
/// drawn separately. Enlarged type gets a separate solid field.
class EveningArt extends StatelessWidget {
  const EveningArt({super.key});
  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/art/evening.webp',
    excludeFromSemantics: true,
    matchTextDirection: true,
    gaplessPlayback: true,
    fit: BoxFit.cover,
    alignment: Alignment.centerRight,
    errorBuilder: (_, _, _) => const ColoredBox(color: lakeInk),
  );
}

class Landscape extends StatelessWidget {
  const Landscape({
    super.key,
    required this.child,
    required this.footer,
    this.cover = false,
    this.setup = false,
    required this.onTap,
  });
  final bool cover, setup;
  final Widget child, footer;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final separate =
        MediaQuery.textScalerOf(context).scale(16) > 20 ||
        MediaQuery.highContrastOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final body = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: cover ? AppSpace.md : AppSpace.lg,
        vertical: AppSpace.md,
      ),
      child: child,
    );
    final radius = BorderRadius.circular(cover ? 0 : AppRadius.lg);
    return LifePressable(
      onTap: onTap,
      borderRadius: radius,
      backgroundColor: lakeInk,
      highlightColor: cream.withValues(alpha: .09),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (separate) ...[
            const AspectRatio(aspectRatio: 2.5, child: EveningArt()),
            body,
          ] else
            Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [
                const Positioned.fill(child: EveningArt()),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: rtl
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        end: rtl ? Alignment.centerLeft : Alignment.centerRight,
                        colors: [
                          lakeInk,
                          lakeInk.withValues(alpha: .88),
                          lakeInk.withValues(alpha: 0),
                        ],
                        stops: const [0, .42, .85],
                      ),
                    ),
                  ),
                ),
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [lakeInk, lakeClear, lakeClear, lakeInk],
                        stops: [0, .17, .78, 1],
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 160),
                  child: FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: setup ? .58 : .68,
                    child: body,
                  ),
                ),
              ],
            ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: cover ? AppSpace.md : AppSpace.lg,
              vertical: AppSpace.sm,
            ),
            child: footer,
          ),
        ],
      ),
    );
  }
}

/// Four stable destinations with a custom sketched glyph and selection mark.
class AlmanacDock extends StatelessWidget {
  const AlmanacDock({
    super.key,
    required this.labels,
    required this.index,
    required this.select,
    this.create,
  });
  final int index;
  final List<String> labels;
  final ValueChanged<int> select;
  final Widget? create;
  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (final (i, label) in labels.indexed) ...[
                if (i == 2 && create != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: create!,
                  ),
                Expanded(
                  child: LifePressable(
                    onTap: () => select(i),
                    semanticSelected: i == index,
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: _reducedMotion(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 200),
                            curve: Curves.easeOut,
                            height: 3,
                            width: i == index ? 28 : 0,
                            decoration: BoxDecoration(
                              color: colors.secondary,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(height: 6),
                          CustomPaint(
                            size: const Size.square(24),
                            painter: _Destination(
                              i,
                              i == index
                                  ? colors.secondary
                                  : colors.onSurfaceVariant,
                              active: i == index,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontFamilyFallback:
                                  LifeTextStyles.fallbackFamilies,
                              fontSize: AppType.caption,
                              fontWeight: i == index
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: i == index
                                  ? colors.secondary
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Destination extends CustomPainter {
  const _Destination(this.index, this.color, {this.active = false});
  final int index;
  final Color color;
  final bool active;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = active ? 2.0 : 1.6;
    void line(double x, double y, double u, double v) =>
        canvas.drawLine(Offset(x, y), Offset(u, v), p);
    switch (index) {
      case 0:
        canvas.drawArc(
          const Rect.fromLTWH(6, 9, 12, 12),
          math.pi,
          math.pi,
          false,
          p,
        );
        for (var i = 0; i < 5; i++) {
          final d = Offset.fromDirection(math.pi + i * math.pi / 4);
          canvas.drawLine(
            const Offset(12, 15) + d * 8.5,
            const Offset(12, 15) + d * 10.5,
            p,
          );
        }
        line(2, 16, 22, 16);
        line(6, 20, 18, 20);
      case 1:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 5, 18, 16),
            const Radius.circular(4),
          ),
          p,
        );
        line(8, 3, 8, 7);
        line(16, 3, 16, 7);
        line(3, 10, 21, 10);
        line(9, 15, 11, 17);
        line(11, 17, 15, 13);
      case 2:
        // Open Qur'an book pages with center spine and delicate verse lines.
        canvas.drawPath(
          Path()
            ..moveTo(12, 6)
            ..quadraticBezierTo(7.5, 4.5, 3, 6)
            ..lineTo(3, 19)
            ..quadraticBezierTo(7.5, 17.5, 12, 19)
            ..quadraticBezierTo(16.5, 17.5, 21, 19)
            ..lineTo(21, 6)
            ..quadraticBezierTo(16.5, 4.5, 12, 6)
            ..close(),
          p,
        );
        line(12, 6, 12, 19);
        line(5.5, 9.5, 9.5, 9.2);
        line(5.5, 13.0, 9.5, 12.7);
        line(14.5, 9.2, 18.5, 9.5);
        line(14.5, 12.7, 18.5, 13.0);
      case 3:
        for (final x in [3.0, 14.0]) {
          for (final y in [3.0, 14.0]) {
            canvas.drawRRect(
              RRect.fromRectAndCorners(
                Rect.fromLTWH(x, y, 7, 7),
                topLeft: const Radius.circular(4),
                bottomRight: const Radius.circular(4),
              ),
              p,
            );
          }
        }
    }
  }

  @override
  bool shouldRepaint(_Destination old) =>
      old.index != index || old.color != color || old.active != active;
}

/// Wrapping alternatives keep each label and selected mark together.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.options,
    required this.index,
    required this.select,
  });
  final List<String> options;
  final int index;
  final ValueChanged<int> select;

  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    return Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.sm,
      children: [
        for (final (i, label) in options.indexed)
          LifePressable(
            onTap: () => select(i),
            semanticSelected: i == index,
            inMutuallyExclusiveGroup: true,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            backgroundColor: i == index
                ? colors.primaryContainer
                : colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              side: BorderSide(
                color: i == index ? colors.primary : colors.outlineVariant,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (i == index) ...[
                      LifeIcon(
                        LifeIconId.check,
                        size: 16,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: LifeTextStyles.fallbackFamilies,
                          fontWeight: FontWeight.w700,
                          color: i == index
                              ? colors.onPrimaryContainer
                              : colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class WelcomeMasthead extends StatelessWidget {
  const WelcomeMasthead({super.key});
  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          const Positioned.fill(child: EveningArt()),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: rtl ? Alignment.centerRight : Alignment.centerLeft,
                  end: rtl ? Alignment.centerLeft : Alignment.centerRight,
                  colors: [
                    lakeInk,
                    lakeInk.withValues(alpha: .80),
                    lakeInk.withValues(alpha: 0),
                  ],
                  stops: const [0, .4, .78],
                ),
              ),
            ),
          ),
          FractionallySizedBox(
            widthFactor: .58,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 24, 0, 24),
              child: Semantics(
                header: true,
                child: const Text(
                  'My Muslim Life',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: 'Editorial',
                    fontSize: AppType.pageTitle,
                    height: 1.03,
                    color: cream,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A continuous sky, one live answer and a sheet edge. Keep foreground
/// actions separate so the calendar, profile and timetable are distinct.
class DayCover extends StatelessWidget {
  const DayCover({
    super.key,
    required this.title,
    required this.date,
    required this.settingsLabel,
    required this.openDate,
    required this.openSettings,
    required this.answer,
  });
  final String title, date, settingsLabel;
  final VoidCallback openDate, openSettings;
  final Widget answer;
  @override
  Widget build(BuildContext context) {
    final theme = LifeTheme.of(context);
    return ColoredBox(
      color: lakeInk,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.md,
              AppSpace.md,
              AppSpace.md,
              0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.text.displayLarge.copyWith(color: cream),
                        ),
                      ),
                      LifePressable(
                        onTap: openDate,
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                        highlightColor: cream.withValues(alpha: 0.08),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            widthFactor: 1,
                            child: Text(
                              date,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Manrope',
                                fontFamilyFallback:
                                    LifeTextStyles.fallbackFamilies,
                                color: creamSoft,
                                fontSize: AppType.label,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                LifeIconButton(
                  tooltip: settingsLabel,
                  onPressed: openSettings,
                  kind: LifeIconButtonKind.outlined,
                  borderColor: cream.withValues(alpha: .32),
                  color: cream,
                  icon: LifeIconId.settings,
                ),
              ],
            ),
          ),
          answer,
          const SizedBox(height: AppSpace.sm),
          Container(
            height: 20,
            decoration: BoxDecoration(
              color: theme.palette.ground,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.lg),
              ),
              border: theme.palette.isDark
                  ? Border(top: BorderSide(color: theme.palette.outlineVariant))
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// Unified calm surface for shortcuts; colour lives only in the small icon
/// badge so the prayer arches and Daily Ayah card own the attention budget.
class ShortcutRow extends StatelessWidget {
  const ShortcutRow({
    super.key,
    required this.title,
    required this.icon,
    required this.tint,
    required this.foreground,
    required this.onTap,
  });
  final String title;
  final LifeIconId icon;
  final Color tint, foreground;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    final radius = BorderRadius.circular(AppRadius.md);
    return LifePressable(
      onTap: onTap,
      borderRadius: radius,
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.md,
            vertical: 12,
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
                alignment: Alignment.center,
                child: LifeIcon(icon, color: foreground, size: 18),
              ),
              const SizedBox(width: AppSpace.sm + 4),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: LifeTextStyles.fallbackFamilies,
                    fontWeight: FontWeight.w700,
                    fontSize: AppType.bodySmall,
                    color: colors.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A private, reversible action for each prayer. Never show a score.
class PrayerChecks extends StatelessWidget {
  const PrayerChecks({
    super.key,
    required this.labels,
    required this.mask,
    required this.change,
  });
  final List<String> labels;
  final int mask;
  final void Function(int, bool) change;
  static const marks = [
    LifeIconId.wbTwilight,
    LifeIconId.wbSunny,
    LifeIconId.wbCloudy,
    LifeIconId.nightsStay,
    LifeIconId.bedtime,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    return LayoutBuilder(
      builder: (context, box) {
        final large =
            MediaQuery.textScalerOf(context).scale(14) > 17 ||
            box.maxWidth < 288;
        Widget entry(int i) {
          final checked = mask & (1 << i) != 0;
          final width = large
              ? 56.0
              : ((box.maxWidth - 32) / 5).clamp(48.0, 64.0);
          final arch = BorderRadius.vertical(
            top: Radius.circular(width / 2),
            bottom: const Radius.circular(10),
          );
          final label = Text(
            labels[i],
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: LifeTextStyles.fallbackFamilies,
              fontSize: large ? AppType.bodySmall : AppType.caption,
              fontWeight: checked ? FontWeight.w800 : FontWeight.w600,
              color: colors.onSurface,
            ),
          );
          return LifePressable(
            onTap: () => change(i, !checked),
            semanticButton: true,
            semanticChecked: checked,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  SizedBox(
                    width: width,
                    height: width * 1.32,
                    child: ClipRRect(
                      borderRadius: arch,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // A single 5-panel asset. Keep the scene index independent of RTL.
                          OverflowBox(
                            maxWidth: width * 5,
                            minWidth: width * 5,
                            alignment: Alignment((i - 2) / 2.0, 0),
                            child: Image.asset(
                              'assets/art/daylight.webp',
                              fit: BoxFit.fill,
                              excludeFromSemantics: true,
                              errorBuilder: (_, _, _) => ColoredBox(
                                color: colors.surface,
                                child: LifeIcon(
                                  marks[i],
                                  color: colors.onSurface,
                                ),
                              ),
                            ),
                          ),
                          AnimatedContainer(
                            duration: _reducedMotion(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 180),
                            color: checked
                                ? lakeInk.withValues(alpha: .65)
                                : const Color(0x00000000),
                            child: checked
                                ? const Center(
                                    child: LifeIcon(
                                      LifeIconId.check,
                                      color: cream,
                                      size: 30,
                                      strokeWidth: 2.2,
                                    ),
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  label,
                ],
              ),
            ),
          );
        }

        if (large) {
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < labels.length; i++)
                SizedBox(width: (box.maxWidth - 8) / 2, child: entry(i)),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < labels.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: entry(i)),
            ],
          ],
        );
      },
    );
  }
}
