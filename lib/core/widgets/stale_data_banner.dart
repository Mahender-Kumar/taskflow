import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Shown above a list when it was served from the offline cache (Task 08:
/// "clearly indicate when displayed data may be stale").
class StaleDataBanner extends StatelessWidget {
  const StaleDataBanner({super.key, this.cachedAt, this.pendingOpsCount = 0});

  final DateTime? cachedAt;
  final int pendingOpsCount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final formatted = cachedAt != null ? DateFormat('MMM d, h:mm a').format(cachedAt!) : 'earlier';
    return Material(
      color: scheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.cloud_off, size: 18, color: scheme.onTertiaryContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                pendingOpsCount > 0
                    ? "You're offline — showing data cached from $formatted. $pendingOpsCount change${pendingOpsCount == 1 ? '' : 's'} will sync once you're back online."
                    : "You're offline — showing data cached from $formatted.",
                style: TextStyle(color: scheme.onTertiaryContainer, fontSize: 12.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
