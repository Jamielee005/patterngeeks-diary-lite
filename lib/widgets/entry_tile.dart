import 'package:flutter/material.dart';
import '../models/entry_kind.dart';
import '../models/journal_entry.dart';
import '../theme/app_tokens.dart';
import 'ui.dart';

/// One entry on the day's timeline: a left time gutter, a rail with the entry's
/// badge as its node, and the title/detail. The rail line connects entries
/// within a day (drawn above unless [isFirst], below unless [isLast]).
class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  final JournalEntry entry;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  static const double _node = 40;
  static const double _railWidth = 44;

  IconData get _icon => entry.kind == EntryKind.event
      ? iconForEventCategory(entry.category ?? 'other')
      : entry.kind.icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = entry.kind.color(c);
    final subtitle = entry.displaySubtitle;
    final semantic = [
      _time(entry.occurredAt),
      entry.displayTitle,
      if (subtitle.isNotEmpty) subtitle,
    ].join(', ');

    return Pressable(
      onTap: onTap,
      scale: 0.985,
      semanticLabel: '$semantic. Double tap to open.',
      child: ExcludeSemantics(
        child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Time gutter.
            SizedBox(
              width: 58,
              child: Padding(
                padding: const EdgeInsets.only(top: space4),
                child: Text(
                  _time(entry.occurredAt),
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: c.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            const SizedBox(width: space12),
            // Rail + node.
            SizedBox(
              width: _railWidth,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  Positioned(
                    top: isFirst ? _node / 2 : 0,
                    bottom: isLast ? null : 0,
                    height: isLast ? _node / 2 : null,
                    child: Container(width: 2, color: c.hairline),
                  ),
                  SoftIconBadge(icon: _icon, color: color, size: _node),
                ],
              ),
            ),
            const SizedBox(width: space12),
            // Content.
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: space20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: space4),
                    Text(
                      entry.displayTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: space2),
                      Text(
                        subtitle,
                        style: TextStyle(color: c.textSecondary, height: 1.35),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  static String _time(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour < 12 ? 'AM' : 'PM';
    return '$h:$m $period';
  }
}
