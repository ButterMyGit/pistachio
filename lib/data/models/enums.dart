enum AccountType {
  brokerage('brokerage', 'Brokerage', 'investment.png'),
  rothIra('roth_ira', 'Roth IRA', 'plant.png'),
  traditionalIra('traditional_ira', 'Traditional IRA / 401(k)', 'tree.png'),
  cryptoExchange('crypto_exchange', 'Crypto Exchange', 'crypto.png'),
  selfCustodyWallet('self_custody_wallet', 'Self-Custody Wallet', 'padlock.png'),
  physicalVault('physical_vault', 'Physical Vault / Safe', 'safe-box.png'),
  cashHysa('cash_hysa', 'Cash / HYSA', 'bank.png'),
  custom('custom', 'Custom Account', 'wallet.png');

  const AccountType(this.dbValue, this.label, this.defaultIcon);
  final String dbValue;
  final String label;
  final String defaultIcon;

  static AccountType fromDb(String v) => AccountType.values.firstWhere(
        (e) => e.dbValue == v,
        orElse: () => AccountType.brokerage,
      );
}

enum AssetClass {
  equity('equity', 'Equities & Funds', 'charts.png'),
  preciousMetal('precious_metal', 'Precious Metals', 'diamond.png'),
  digitalAsset('digital_asset', 'Digital Assets', 'crypto.png'),
  cash('cash', 'Cash', 'cash-bill-dollar.png');

  const AssetClass(this.dbValue, this.label, this.defaultIcon);
  final String dbValue;
  final String label;
  final String defaultIcon;

  static AssetClass fromDb(String v) => AssetClass.values.firstWhere(
        (e) => e.dbValue == v,
        orElse: () => AssetClass.equity,
      );
}

enum AssetSubType {
  stock('stock', 'Stock'),
  etf('etf', 'ETF'),
  mutualFund('mutual_fund', 'Mutual Fund'),
  bond('bond', 'Bond'),
  metal('metal', 'Physical Metal'),
  crypto('crypto', 'Cryptocurrency'),
  fiat('fiat', 'Fiat Cash'),
  other('other', 'Other');

  const AssetSubType(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static AssetSubType fromDb(String v) => AssetSubType.values.firstWhere(
        (e) => e.dbValue == v,
        orElse: () => AssetSubType.stock,
      );
}

enum CostBasisMethod {
  fifo('fifo', 'FIFO (First-In, First-Out)'),
  averageCost('average_cost', 'Average Cost'),
  specificLot('specific_lot', 'Specific Lot');

  const CostBasisMethod(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static CostBasisMethod fromDb(String v) => CostBasisMethod.values.firstWhere(
        (e) => e.dbValue == v,
        orElse: () => CostBasisMethod.fifo,
      );
}

enum DividendBehavior {
  pendingQueue('pending_queue', 'Pending Confirmation Queue'),
  autoPost('auto_post', 'Auto-Post on Pay Date');

  const DividendBehavior(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static DividendBehavior fromDb(String v) => DividendBehavior.values.firstWhere(
        (e) => e.dbValue == v,
        orElse: () => DividendBehavior.pendingQueue,
      );
}

enum ActivityType {
  buy('buy', 'Buy', true),
  sell('sell', 'Sell', true),
  deposit('deposit', 'Deposit', false),
  withdrawal('withdrawal', 'Withdrawal', false),
  dividend('dividend', 'Dividend', true),
  transferInternal('transfer_internal', 'Internal Transfer', false),
  transferExternalIn('transfer_external_in', 'External Transfer In', false),
  transferExternalOut('transfer_external_out', 'External Transfer Out', false),
  fundConversion('fund_conversion', 'Fund / FX Conversion', false),
  split('split', 'Stock Split', true),
  fee('fee', 'Fee', false),
  interest('interest', 'Interest / Staking', false),
  tax('tax', 'Tax', false),
  credit('credit', 'Credit / Rebate', false);

  const ActivityType(this.dbValue, this.label, this.requiresAsset);
  final String dbValue;
  final String label;
  final bool requiresAsset;

  static ActivityType fromDb(String v) => ActivityType.values.firstWhere(
        (e) => e.dbValue == v,
        orElse: () => ActivityType.buy,
      );
}

enum PendingActionType {
  dividend('dividend', 'Dividend'),
  split('split', 'Stock Split');

  const PendingActionType(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static PendingActionType fromDb(String v) =>
      PendingActionType.values.firstWhere(
        (e) => e.dbValue == v,
        orElse: () => PendingActionType.dividend,
      );
}

enum PendingActionStatus {
  pending('pending'),
  approved('approved'),
  dismissed('dismissed');

  const PendingActionStatus(this.dbValue);
  final String dbValue;

  static PendingActionStatus fromDb(String v) =>
      PendingActionStatus.values.firstWhere(
        (e) => e.dbValue == v,
        orElse: () => PendingActionStatus.pending,
      );
}

/// Standard 11 GICS Financial Sectors + fallback buckets for full-portfolio view.
class FinancialSectors {
  static const List<String> gicsSectors = [
    'Technology',
    'Financial Services',
    'Healthcare',
    'Consumer Cyclical',
    'Communication Services',
    'Industrials',
    'Consumer Defensive',
    'Energy',
    'Utilities',
    'Real Estate',
    'Basic Materials',
  ];

  static String normalize(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'Other Equity';
    final low = raw.trim().toLowerCase();
    if (low.contains('tech')) return 'Technology';
    if (low.contains('financ')) return 'Financial Services';
    if (low.contains('health')) return 'Healthcare';
    if (low.contains('cyclical') || low.contains('discretionary')) {
      return 'Consumer Cyclical';
    }
    if (low.contains('communic')) return 'Communication Services';
    if (low.contains('industr')) return 'Industrials';
    if (low.contains('defensive') || low.contains('staple')) {
      return 'Consumer Defensive';
    }
    if (low.contains('energy')) return 'Energy';
    if (low.contains('utilit')) return 'Utilities';
    if (low.contains('real estate') || low.contains('realestate')) {
      return 'Real Estate';
    }
    if (low.contains('material')) return 'Basic Materials';
    return raw.trim();
  }
}
