import 'package:flutter/material.dart';

import '../models/entry.dart';
import '../theme/app_theme.dart';
import 'diary_header.dart';

class EntryCard extends StatelessWidget {
  const EntryCard({
    super.key,
    required this.entry,
    required this.onTap,
    this.showDate = false,
    this.onToggleFavorite,
    this.onDismissed,
  });

  final Entry entry;
  final VoidCallback onTap;
  final bool showDate;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onDismissed;

  @override
  Widget build(BuildContext context) {
    final meal = entry.kind == EntryKind.meal;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = meal
        ? (isDark ? AppColors.darkRust : AppColors.rust)
        : (isDark ? AppColors.darkHydration : AppColors.hydration);
    final avatarBg = meal
        ? (isDark
            ? AppColors.darkRust.withValues(alpha: 0.18)
            : AppColors.softRust)
        : (isDark
            ? AppColors.darkHydration.withValues(alpha: 0.18)
            : AppColors.softHydration);

    final metaParts = <String>[
      entry.kind.label,
      entry.occasion,
      if (showDate) dateLabel(context, entry.at),
      timeLabel(context, entry.at),
      if (entry.volumeMl > 0) '${entry.volumeMl} ml',
      if (entry.calories > 0) '${entry.calories} kcal',
    ];

    final card = Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: avatarBg,
                child: Icon(entry.kind.icon, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(
                            entry.rating.clamp(1, 5),
                            (_) => const Icon(
                              Icons.star_rounded,
                              size: 15,
                              color: AppColors.honey,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      metaParts.join(' · '),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (entry.tag.isNotEmpty || entry.pending) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (entry.tag.isNotEmpty)
                            _TagPill(
                              icon: Icons.sell_outlined,
                              label: entry.tag,
                            ),
                          if (entry.pending)
                            const _TagPill(
                              icon: Icons.cloud_upload_outlined,
                              label: 'Pending sync',
                              highlightColor: AppColors.rust,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (onToggleFavorite != null)
                IconButton(
                  tooltip: entry.isFavorite
                      ? 'Remove from favourites'
                      : 'Mark as favourite',
                  onPressed: onToggleFavorite,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    entry.isFavorite ? Icons.favorite : Icons.favorite_border,
                    size: 20,
                    color: entry.isFavorite ? AppColors.berry : null,
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsets.only(top: 8, left: 4),
                  child: Icon(Icons.chevron_right, size: 20),
                ),
            ],
          ),
        ),
      ),
    );

    if (onDismissed == null) return card;

    return Dismissible(
      key: ValueKey('dismiss_${entry.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismissed!(),
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.error,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(
          Icons.delete_outline,
          color: Theme.of(context).colorScheme.onError,
        ),
      ),
      child: card,
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({
    required this.icon,
    required this.label,
    this.highlightColor,
  });

  final IconData icon;
  final String label;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = highlightColor ?? scheme.onSurface.withValues(alpha: 0.78);
    final bg = highlightColor != null
        ? highlightColor!.withValues(alpha: 0.14)
        : scheme.surfaceContainerHighest;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
