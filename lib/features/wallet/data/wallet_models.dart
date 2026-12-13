/// Models for the wallet endpoints: balance, transactions, earnings.
///
/// Field names mirror what the live API sends.
/// `docs/mobile-api-specification.md` names a few of them differently
/// (`balance`, `pendingAmount`); those are read as fallbacks so either shape
/// parses. Money arrives as a number and is kept as [num] — the client never
/// does arithmetic on it, only formats it.
library;

import '../../../core/utils/server_time.dart';

/// Balance summary (`GET /mobile/wallet/overview`).
///
/// The same shape rides inside the home feed's `wallet` block, where only the
/// first three fields are present — the rest default to zero.
class WalletOverview {
  const WalletOverview({
    required this.availableBalance,
    required this.pendingBalance,
    required this.lifetimeEarnings,
    required this.totalWithdrawn,
    required this.pendingRewards,
    required this.completedRewards,
    this.withdrawableBalance,
    this.nonWithdrawableBalance = 0,
    this.lockedBalance = 0,
    this.owedAmount = 0,
  });

  /// Everything in the wallet that can be used now. Part of it may be
  /// spend-only — see [withdrawableBalance].
  final num availableBalance;

  /// Earned but still held by fraud validation.
  final num pendingBalance;
  final num lifetimeEarnings;
  final num totalWithdrawn;
  final int pendingRewards;
  final int completedRewards;

  /// The part of [availableBalance] that can be withdrawn: earnings. Money
  /// that came in (top-ups, refunds, shop cashback) is spend-only
  /// ([nonWithdrawableBalance]) — API changes 2026-11-28 §1. Null from older
  /// servers, where all of it was withdrawable.
  final num? withdrawableBalance;
  final num nonWithdrawableBalance;

  /// In withdrawals not paid yet; not part of [availableBalance]
  /// (2026-11-30-c §3).
  final num lockedBalance;

  /// Owed to the platform after a refunded order or a charged-back top-up;
  /// withdrawals are blocked while it is above 0 (2026-11-30-d §2).
  final num owedAmount;

  /// The most a withdrawal can be.
  num get withdrawable => withdrawableBalance ?? availableBalance;

  static const empty = WalletOverview(
    availableBalance: 0,
    pendingBalance: 0,
    lifetimeEarnings: 0,
    totalWithdrawn: 0,
    pendingRewards: 0,
    completedRewards: 0,
  );

  factory WalletOverview.fromJson(Map<String, dynamic> json) => WalletOverview(
    availableBalance:
        (json['availableBalance'] ?? json['balance']) as num? ?? 0,
    pendingBalance:
        (json['pendingBalance'] ?? json['pendingAmount']) as num? ?? 0,
    lifetimeEarnings: json['lifetimeEarnings'] as num? ?? 0,
    totalWithdrawn: json['totalWithdrawn'] as num? ?? 0,
    pendingRewards: (json['pendingRewards'] as num?)?.toInt() ?? 0,
    completedRewards: (json['completedRewards'] as num?)?.toInt() ?? 0,
    withdrawableBalance: json['withdrawableBalance'] as num?,
    nonWithdrawableBalance: json['nonWithdrawableBalance'] as num? ?? 0,
    lockedBalance: json['lockedBalance'] as num? ?? 0,
    owedAmount: json['owedAmount'] as num? ?? 0,
  );
}

/// Which way a transaction moved money (`flow`, API changes 2026-11-30 §9
/// and 2026-12-03-e §2).
enum MoneyFlow {
  /// Into the wallet.
  moneyIn,

  /// Out of the wallet.
  moneyOut,

  /// Pending or locked: set aside, not spendable.
  held,
  unknown;

  static MoneyFlow parse(String? raw) => switch (raw?.toUpperCase()) {
    'IN' => moneyIn,
    'OUT' => moneyOut,
    'HELD' => held,
    _ => unknown,
  };
}

/// One ledger row (`GET /mobile/wallet/transactions`).
///
/// This is the wallet's own record of money moving, and it is the only feed
/// that covers every earning type — `/mobile/rewards/history` only carries
/// campaign and ad rewards, so a survey payout never appears there.
class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.status,
    required this.description,
    this.flow = MoneyFlow.unknown,
    this.createdAt,
  });

  final String id;

  /// `REWARD`, `REWARD_PENDING`, `REWARD_APPROVED`, `BONUS`, `WITHDRAWAL`,
  /// `ADMIN_ADJUSTMENT`, `CAMPAIGN_CASHBACK`, `CAMPAIGN_CASHBACK_REVERSAL`,
  /// `INCENTIVE_REVERSAL`, `BNPL_REPAYMENT`, `CHARGEBACK`,
  /// `RECEIVABLE_RECOVERY`.
  final String type;

  /// Signed: withdrawals arrive negative.
  final num amount;

  /// `COMPLETED`, `PENDING`, `FAILED`.
  final String status;
  final String description;

  /// Null-safe: [MoneyFlow.unknown] from servers that do not send it.
  final MoneyFlow flow;
  final DateTime? createdAt;

  /// Money that left the wallet: by `flow` when the server sends it, else
  /// by the amount's sign.
  bool get isDebit => switch (flow) {
    MoneyFlow.moneyOut => true,
    MoneyFlow.moneyIn || MoneyFlow.held => false,
    MoneyFlow.unknown => amount < 0,
  };
  bool get isPending => status.toUpperCase() == 'PENDING';
  bool get isFailed => status.toUpperCase() == 'FAILED';

  /// An ad reward is booked as two rows of the same amount: `REWARD_PENDING`
  /// when the view is recorded, then `REWARD_APPROVED` when it is paid. Only
  /// the second moves the balance; showing both would list every ad twice.
  /// Money still on hold shows in [WalletOverview.pendingBalance].
  bool get isLedgerNote => type.toUpperCase() == 'REWARD_PENDING';

  /// Which earning type paid this out, inferred from [type] and the
  /// description the server writes ("Completed Survey: …", "Ad Reward: …").
  /// The API sends no category field, so the text is the only signal.
  WalletActivityKind get kind {
    switch (type.toUpperCase()) {
      case 'WITHDRAWAL':
        return WalletActivityKind.withdrawal;
      case 'CAMPAIGN_CASHBACK':
        return WalletActivityKind.cashback;
      case 'CAMPAIGN_CASHBACK_REVERSAL':
        return WalletActivityKind.cashbackReversal;
      case 'INCENTIVE_REVERSAL':
        return WalletActivityKind.bonusReversal;
      case 'BNPL_REPAYMENT':
        return WalletActivityKind.bnplRepayment;
      case 'CHARGEBACK':
        return WalletActivityKind.chargeback;
      case 'RECEIVABLE_RECOVERY':
        return WalletActivityKind.recovery;
    }
    final text = description.toLowerCase();
    if (text.contains('survey')) return WalletActivityKind.survey;
    if (text.contains('quiz')) return WalletActivityKind.quiz;
    if (text.contains('campaign')) return WalletActivityKind.campaign;
    if (text.contains('ad')) return WalletActivityKind.ad;
    return WalletActivityKind.other;
  }

  factory WalletTransaction.fromJson(Map<String, dynamic> json) =>
      WalletTransaction(
        id: json['id']?.toString() ?? '',
        type: json['type'] as String? ?? '',
        amount: json['amount'] as num? ?? 0,
        status: json['status'] as String? ?? '',
        description: json['description'] as String? ?? '',
        flow: MoneyFlow.parse(json['flow'] as String?),
        createdAt: ServerTime.parse(json['createdAt']),
      );
}

/// What a transaction was for — drives its icon and tint.
enum WalletActivityKind {
  ad,
  survey,
  quiz,
  campaign,
  withdrawal,

  /// Purchase cashback paid once the order was delivered.
  cashback,

  /// Cashback taken back after the order was refunded.
  cashbackReversal,

  /// An incentive bonus paid on top of a cashback, taken back after the
  /// order was refunded.
  bonusReversal,

  /// A buy-now-pay-later instalment paid from the wallet.
  bnplRepayment,

  /// A top-up the payment provider charged back after it was spent.
  chargeback,

  /// Money owed to the platform, recovered from new money in the wallet.
  recovery,
  other,
}

/// Earnings totals (`GET /mobile/wallet/earnings-summary`).
class EarningsSummary {
  const EarningsSummary({
    required this.today,
    required this.thisWeek,
    required this.thisMonth,
    required this.lifetime,
  });

  final num today;
  final num thisWeek;
  final num thisMonth;
  final num lifetime;

  factory EarningsSummary.fromJson(Map<String, dynamic> json) =>
      EarningsSummary(
        today: json['today'] as num? ?? 0,
        thisWeek: json['thisWeek'] as num? ?? 0,
        thisMonth: json['thisMonth'] as num? ?? 0,
        lifetime: json['lifetime'] as num? ?? 0,
      );
}

/// Earning habits (`GET /mobile/wallet/insights`).
///
/// [highestEarningDay] is free text — the API answers `"N/A"` for a user with
/// no history, so it is shown as-is rather than parsed as a date.
class WalletInsights {
  const WalletInsights({
    required this.highestEarningDay,
    required this.highestEarningAmount,
    required this.adsCompleted,
    required this.averageDailyReward,
  });

  final String highestEarningDay;
  final num highestEarningAmount;
  final int adsCompleted;
  final num averageDailyReward;

  factory WalletInsights.fromJson(Map<String, dynamic> json) => WalletInsights(
    highestEarningDay: json['highestEarningDay']?.toString() ?? 'N/A',
    highestEarningAmount: json['highestEarningAmount'] as num? ?? 0,
    adsCompleted: (json['adsCompleted'] as num?)?.toInt() ?? 0,
    averageDailyReward: json['averageDailyReward'] as num? ?? 0,
  );
}
