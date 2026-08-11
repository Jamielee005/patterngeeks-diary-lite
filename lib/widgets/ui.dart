import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_tokens.dart';

/// Shared, design-system primitives so every surface presses, spaces, and
/// rounds the same way.

/// A tap target that gives a subtle, calm scale-down on press — the tactile
/// signature used across chips, cards, and buttons.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.97,
    this.haptic = false,
    this.semanticLabel,
    this.selected,
    this.minSize,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;
  final String? semanticLabel;

  /// When non-null, exposes a selected state to screen readers (announced as
  /// "selected"/"not selected") so choice controls aren't distinguished by
  /// colour alone.
  final bool? selected;

  /// If set, guarantees the tap target is at least this big in both axes even
  /// when the visible child is smaller — without changing the child's look.
  final double? minSize;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap == null) return;
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    Widget child = widget.child;
    if (widget.minSize != null) {
      child = Center(
        widthFactor: 1,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: widget.minSize!,
            minHeight: widget.minSize!,
          ),
          child: Center(widthFactor: 1, heightFactor: 1, child: widget.child),
        ),
      );
    }

    return Semantics(
      button: widget.onTap != null,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap == null
            ? null
            : () {
                if (widget.haptic) HapticFeedback.selectionClick();
                widget.onTap!();
              },
        child: AnimatedScale(
          scale: _down ? widget.scale : 1.0,
          duration: context.motion(motionFast),
          curve: motionEase,
          child: child,
        ),
      ),
    );
  }
}

/// The full-width call to action. Filled with the accent, or a quiet ghost
/// variant. Fires a medium haptic on a real (enabled) tap.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.ghost = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool ghost;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null;
    final bg = ghost ? Colors.transparent : c.accent;
    final fg = ghost ? c.textSecondary : Colors.white;

    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Pressable(
        onTap: onPressed,
        haptic: true,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(vertical: space12, horizontal: space16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(radiusMd),
            border: ghost ? Border.all(color: c.hairline) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: fg),
                const SizedBox(width: space8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: fg, fontWeight: FontWeight.w600, fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A rounded-square badge holding a kind/category glyph over a soft tint of
/// its own color — the recurring visual anchor for an entry.
class SoftIconBadge extends StatelessWidget {
  const SoftIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 40,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, color: color, size: size * 0.5),
    );
  }
}

/// A round, quiet icon button for headers and navigation — a 48pt tap target
/// with a soft surface, used for search / calendar / export / back.
class IconActionButton extends StatelessWidget {
  const IconActionButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.filledSurface = true,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String semanticLabel;
  final bool filledSurface;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      haptic: true,
      semanticLabel: semanticLabel,
      child: Container(
        width: kMinTapTarget,
        height: kMinTapTarget,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: filledSurface ? c.surface : Colors.transparent,
          shape: BoxShape.circle,
          border: filledSurface ? Border.all(color: c.hairline) : null,
        ),
        child: Icon(icon, size: 20, color: c.textSecondary),
      ),
    );
  }
}

/// A small, muted, tracked-out section label.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        color: context.colors.textMuted,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
  }
}

/// The bottom-sheet grab handle.
class GrabHandle extends StatelessWidget {
  const GrabHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: context.colors.hairline,
        borderRadius: BorderRadius.circular(radiusPill),
      ),
    );
  }
}
