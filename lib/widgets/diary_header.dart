import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/app_theme.dart';

String dateLabel(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatMediumDate(date);

String fullDateLabel(DateTime date) =>
    DateFormat('EEEE, d MMMM yyyy').format(date);

String timeLabel(BuildContext context, DateTime date) =>
    TimeOfDay.fromDateTime(date).format(context);

class DiaryCover extends StatelessWidget {
  const DiaryCover(
    this.title,
    this.subtitle, {
    super.key,
    this.badge,
    this.action,
  });

  final String title;
  final String subtitle;
  final String? badge;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.ink, AppColors.deepForest],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (badge != null) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      badge!,
                      style: const TextStyle(
                        color: AppColors.paper,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.paper,
                    fontFamily: 'serif',
                    fontWeight: FontWeight.w700,
                    fontSize: 27,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFE0E7D4),
                    height: 1.35,
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(height: 12),
                  action!,
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          const CustomPaint(
            size: Size(72, 84),
            painter: CitrusPainter(),
          ),
        ],
      ),
    );
  }
}

/// Botanical citrus cross-section and leaf drawn in logical pixels.
class CitrusPainter extends CustomPainter {
  const CitrusPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    final c = Offset(size.width * .48, size.height * .60);
    canvas.drawOval(
      const Rect.fromLTWH(37, 4, 29, 13),
      paint..color = const Color(0xFF9DBB87),
    );
    canvas.drawCircle(c, 33, paint..color = const Color(0xFFE79B5A));
    canvas.drawCircle(c, 29, paint..color = const Color(0xFFFFE6BD));
    for (var i = 0; i < 9; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: 26),
        i * 2 * math.pi / 9 + .05,
        2 * math.pi / 9 - .10,
        true,
        paint..color = const Color(0xFFDA7341),
      );
    }
    canvas.drawCircle(c, 3, paint..color = const Color(0xFFFFE6BD));
  }

  @override
  bool shouldRepaint(CitrusPainter oldDelegate) => false;
}

/// Clear visual banner communicating real-time online/offline cache state
/// and queued offline Firestore writes.
class SyncStatusBanner extends StatelessWidget {
  const SyncStatusBanner({
    super.key,
    required this.cached,
    required this.hasPendingChanges,
    required this.pendingCount,
    this.readError,
    this.onRetry,
  });

  final bool cached;
  final bool hasPendingChanges;
  final int pendingCount;
  final String? readError;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (readError != null) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: Theme.of(context).colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                readError!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ),
            if (onRetry != null)
              TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (!cached && !hasPendingChanges) {
      return const SizedBox.shrink();
    }

    final isPending = hasPendingChanges;
    final bgColor = isPending ? AppColors.softRust : AppColors.softHydration;
    final fgColor = isPending ? AppColors.rust : AppColors.hydration;
    final label = isPending
        ? 'Pending sync · ${pendingCount > 0 ? "$pendingCount record(s)" : "changes"} queued on device'
        : 'Offline cache · Showing locally stored journal records';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fgColor.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Icon(
            isPending ? Icons.cloud_upload_outlined : Icons.cloud_off_outlined,
            size: 19,
            color: fgColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: fgColor,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
