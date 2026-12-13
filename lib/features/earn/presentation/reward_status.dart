import '../../../core/utils/formatters.dart';
import '../data/earn_models.dart';

/// Where a reward stands, in one line: the server's reason when it gives
/// one (`statusReason`), and for a held reward the day it must be decided by
/// (`expiresAt`) — API changes 2026-11-30-c §1.
String rewardStatusLine(RewardHistoryItem reward) {
  final reason = reward.statusReason?.trim();
  final hasReason = reason != null && reason.isNotEmpty;
  if (reward.isPending) {
    final line = hasReason ? reason : 'Under review';
    final by = reward.expiresAt;
    return by == null ? line : '$line · decided by ${Formatters.day(by)}';
  }
  if (reward.isRejected) {
    return hasReason ? reason : 'Not approved after review';
  }
  if (reward.isExpired) {
    return hasReason ? reason : 'Expired before it was reviewed';
  }
  return 'Reward added to your wallet';
}
