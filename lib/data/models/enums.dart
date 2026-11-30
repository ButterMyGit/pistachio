enum AccountType {
  brokerage('brokerage', 'Brokerage', 'investment.png'),
  rothIra('roth_ira', 'Roth IRA', 'plant.png'),
  traditionalIra('traditional_ira', 'Traditional IRA / 401(k)', 'tree.png'),
  cryptoExchange('crypto_exchange', 'Crypto Exchange', 'crypto.png'),
  selfCustodyWallet('self_custody_wallet', 'Self-Custody Wallet', 'padlock.png'),
  physicalVault('physical_vault', 'Physical Vault / Safe', 'safe-box.png'),
  cashHysa('cash_hysa', 'Cash / HYSA', 'bank.png'),
  collectiblesBinder('collectibles_binder', 'Collectibles / Binder', 'folder.png'),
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
  cash('cash', 'Cash', 'cash-bill-dollar.png'),
  collectible('collectible', 'Collectibles', 'gift.png');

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
  pokemonCard('pokemon_card', 'Pokémon Card'),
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

  /// Built-in GICS sector fallback for widely-held US & global stocks
  /// (ensures accurate sector breakdowns even when Yahoo quoteSummary is rate-limited).
  static const Map<String, String> builtInStockSectors = {
    // Technology
    'AAPL': 'Technology', 'MSFT': 'Technology', 'NVDA': 'Technology',
    'AVGO': 'Technology', 'AMD': 'Technology', 'INTC': 'Technology',
    'QCOM': 'Technology', 'TXN': 'Technology', 'AMAT': 'Technology',
    'LRCX': 'Technology', 'KLAC': 'Technology', 'MU': 'Technology',
    'MRVL': 'Technology', 'ARM': 'Technology', 'TSM': 'Technology',
    'ASML': 'Technology', 'ORCL': 'Technology', 'CRM': 'Technology',
    'ADBE': 'Technology', 'NOW': 'Technology', 'INTU': 'Technology',
    'CSCO': 'Technology', 'IBM': 'Technology', 'ACN': 'Technology',
    'PLTR': 'Technology', 'SNOW': 'Technology', 'CRWD': 'Technology',
    'PANW': 'Technology', 'NET': 'Technology', 'DDOG': 'Technology',
    'SHOP': 'Technology', 'UBER': 'Technology', 'SOUN': 'Technology',
    'SMCI': 'Technology', 'DELL': 'Technology', 'ANET': 'Technology',
    // Communication Services
    'GOOGL': 'Communication Services', 'GOOG': 'Communication Services',
    'META': 'Communication Services', 'NFLX': 'Communication Services',
    'DIS': 'Communication Services', 'TMUS': 'Communication Services',
    'VZ': 'Communication Services', 'T': 'Communication Services',
    'CMCSA': 'Communication Services', 'SPOT': 'Communication Services',
    'RBLX': 'Communication Services', 'RDDT': 'Communication Services',
    // Consumer Cyclical
    'AMZN': 'Consumer Cyclical', 'TSLA': 'Consumer Cyclical',
    'HD': 'Consumer Cyclical', 'LOW': 'Consumer Cyclical',
    'MCD': 'Consumer Cyclical', 'SBUX': 'Consumer Cyclical',
    'NKE': 'Consumer Cyclical', 'BKNG': 'Consumer Cyclical',
    'ABNB': 'Consumer Cyclical', 'CMG': 'Consumer Cyclical',
    'TJX': 'Consumer Cyclical', 'GM': 'Consumer Cyclical',
    'F': 'Consumer Cyclical', 'RIVN': 'Consumer Cyclical',
    'CCL': 'Consumer Cyclical', 'RCL': 'Consumer Cyclical',
    'MAR': 'Consumer Cyclical', 'LULU': 'Consumer Cyclical',
    // Healthcare
    'LLY': 'Healthcare', 'UNH': 'Healthcare', 'JNJ': 'Healthcare',
    'ABBV': 'Healthcare', 'MRK': 'Healthcare', 'PFE': 'Healthcare',
    'TMO': 'Healthcare', 'ABT': 'Healthcare', 'DHR': 'Healthcare',
    'ISRG': 'Healthcare', 'AMGN': 'Healthcare', 'GILD': 'Healthcare',
    'VRTX': 'Healthcare', 'BMY': 'Healthcare', 'NVO': 'Healthcare',
    'CVS': 'Healthcare', 'ELV': 'Healthcare', 'CI': 'Healthcare',
    'HIMS': 'Healthcare',
    // Financial Services
    'BRK-B': 'Financial Services', 'BRK.B': 'Financial Services',
    'JPM': 'Financial Services', 'V': 'Financial Services',
    'MA': 'Financial Services', 'BAC': 'Financial Services',
    'WFC': 'Financial Services', 'GS': 'Financial Services',
    'MS': 'Financial Services', 'C': 'Financial Services',
    'BLK': 'Financial Services', 'SCHW': 'Financial Services',
    'AXP': 'Financial Services', 'SPGI': 'Financial Services',
    'PYPL': 'Financial Services', 'SQ': 'Financial Services',
    'XYZ': 'Financial Services', 'SOFI': 'Financial Services',
    'COIN': 'Financial Services', 'HOOD': 'Financial Services',
    'NU': 'Financial Services', 'IBKR': 'Financial Services',
    // Consumer Defensive
    'WMT': 'Consumer Defensive', 'COST': 'Consumer Defensive',
    'PG': 'Consumer Defensive', 'KO': 'Consumer Defensive',
    'PEP': 'Consumer Defensive', 'PM': 'Consumer Defensive',
    'MO': 'Consumer Defensive', 'MDLZ': 'Consumer Defensive',
    'CL': 'Consumer Defensive', 'TGT': 'Consumer Defensive',
    'KR': 'Consumer Defensive', 'KMB': 'Consumer Defensive',
    // Industrials
    'CAT': 'Industrials', 'GE': 'Industrials', 'GEV': 'Industrials',
    'RTX': 'Industrials', 'LMT': 'Industrials', 'NOC': 'Industrials',
    'BA': 'Industrials', 'HON': 'Industrials', 'UNP': 'Industrials',
    'UPS': 'Industrials', 'FDX': 'Industrials', 'DE': 'Industrials',
    'ETN': 'Industrials', 'WM': 'Industrials', 'RKLB': 'Industrials',
    'SPCX': 'Industrials', 'ASTS': 'Industrials',
    // Energy
    'XOM': 'Energy', 'CVX': 'Energy', 'COP': 'Energy', 'EOG': 'Energy',
    'SLB': 'Energy', 'OXY': 'Energy', 'MPC': 'Energy', 'PSX': 'Energy',
    'VLO': 'Energy', 'KMI': 'Energy', 'WMB': 'Energy',
    // Utilities
    'NEE': 'Utilities', 'SO': 'Utilities', 'DUK': 'Utilities',
    'CEG': 'Utilities', 'VST': 'Utilities', 'AEP': 'Utilities',
    'D': 'Utilities', 'EXC': 'Utilities',
    // Real Estate
    'AMT': 'Real Estate', 'PLD': 'Real Estate', 'EQIX': 'Real Estate',
    'O': 'Real Estate', 'SPG': 'Real Estate', 'PSA': 'Real Estate',
    'DLR': 'Real Estate', 'VICI': 'Real Estate',
    // Basic Materials
    'LIN': 'Basic Materials', 'SHW': 'Basic Materials',
    'APD': 'Basic Materials', 'FCX': 'Basic Materials',
    'NEM': 'Basic Materials', 'GOLD': 'Basic Materials',
    'NUE': 'Basic Materials', 'ECL': 'Basic Materials',
  };

  /// Built-in ETF & Index Mutual Fund look-through GICS sector weights (%).
  static const Map<String, double> _sp500Weights = {
    'Technology': 31.8,
    'Financial Services': 13.5,
    'Healthcare': 11.2,
    'Consumer Cyclical': 10.6,
    'Communication Services': 9.2,
    'Industrials': 8.3,
    'Consumer Defensive': 5.6,
    'Energy': 3.3,
    'Utilities': 2.4,
    'Real Estate': 2.1,
    'Basic Materials': 2.0,
  };

  static const Map<String, Map<String, double>> builtInEtfSectorWeights = {
    'VOO': _sp500Weights,
    'SPY': _sp500Weights,
    'IVV': _sp500Weights,
    'SPLG': _sp500Weights,
    'SWPPX': _sp500Weights,
    'FXAIX': _sp500Weights,
    'VFIAX': _sp500Weights,
    'SPMO': {
      'Technology': 34.2,
      'Financial Services': 18.6,
      'Communication Services': 14.4,
      'Industrials': 10.2,
      'Consumer Cyclical': 8.8,
      'Consumer Defensive': 5.4,
      'Healthcare': 4.1,
      'Utilities': 2.4,
      'Energy': 1.2,
      'Basic Materials': 0.7,
    },
    'VTI': {
      'Technology': 30.2,
      'Financial Services': 13.8,
      'Healthcare': 11.5,
      'Consumer Cyclical': 10.4,
      'Industrials': 9.4,
      'Communication Services': 8.5,
      'Consumer Defensive': 5.6,
      'Energy': 3.6,
      'Real Estate': 2.6,
      'Utilities': 2.4,
      'Basic Materials': 2.0,
    },
    'ITOT': {
      'Technology': 30.2,
      'Financial Services': 13.8,
      'Healthcare': 11.5,
      'Consumer Cyclical': 10.4,
      'Industrials': 9.4,
      'Communication Services': 8.5,
      'Consumer Defensive': 5.6,
      'Energy': 3.6,
      'Real Estate': 2.6,
      'Utilities': 2.4,
      'Basic Materials': 2.0,
    },
    'QQQ': {
      'Technology': 50.8,
      'Communication Services': 15.6,
      'Consumer Cyclical': 13.1,
      'Healthcare': 6.1,
      'Consumer Defensive': 5.9,
      'Industrials': 4.5,
      'Basic Materials': 1.5,
      'Utilities': 1.3,
      'Financial Services': 0.6,
      'Energy': 0.6,
    },
    'QQQM': {
      'Technology': 50.8,
      'Communication Services': 15.6,
      'Consumer Cyclical': 13.1,
      'Healthcare': 6.1,
      'Consumer Defensive': 5.9,
      'Industrials': 4.5,
      'Basic Materials': 1.5,
      'Utilities': 1.3,
      'Financial Services': 0.6,
      'Energy': 0.6,
    },
    'SCHD': {
      'Financial Services': 17.8,
      'Healthcare': 15.7,
      'Consumer Defensive': 14.3,
      'Industrials': 13.2,
      'Energy': 11.4,
      'Technology': 10.2,
      'Consumer Cyclical': 8.8,
      'Communication Services': 5.2,
      'Basic Materials': 2.4,
      'Utilities': 1.0,
    },
    'SCHG': {
      'Technology': 47.5,
      'Communication Services': 13.4,
      'Consumer Cyclical': 13.0,
      'Healthcare': 10.2,
      'Financial Services': 6.8,
      'Industrials': 5.6,
      'Consumer Defensive': 2.0,
      'Basic Materials': 0.8,
      'Energy': 0.7,
    },
    'VUG': {
      'Technology': 48.0,
      'Communication Services': 13.5,
      'Consumer Cyclical': 13.5,
      'Healthcare': 9.0,
      'Industrials': 6.5,
      'Financial Services': 5.5,
      'Consumer Defensive': 2.0,
      'Real Estate': 1.0,
      'Energy': 1.0,
    },
    'VGT': {'Technology': 100.0},
    'XLK': {'Technology': 100.0},
    'SMH': {'Technology': 100.0},
    'SOXX': {'Technology': 100.0},
    'XLF': {'Financial Services': 100.0},
    'XLV': {'Healthcare': 100.0},
    'XLE': {'Energy': 100.0},
    'VNQ': {'Real Estate': 100.0},
    'VXUS': {
      'Financial Services': 21.4,
      'Industrials': 15.2,
      'Technology': 13.6,
      'Consumer Cyclical': 10.8,
      'Healthcare': 9.1,
      'Basic Materials': 7.5,
      'Consumer Defensive': 7.1,
      'Energy': 5.4,
      'Communication Services': 5.1,
      'Utilities': 3.0,
      'Real Estate': 1.8,
    },
    'VT': {
      'Technology': 24.5,
      'Financial Services': 16.4,
      'Industrials': 11.4,
      'Consumer Cyclical': 10.5,
      'Healthcare': 10.4,
      'Communication Services': 7.4,
      'Consumer Defensive': 6.1,
      'Energy': 4.3,
      'Basic Materials': 3.8,
      'Real Estate': 2.6,
      'Utilities': 2.6,
    },
  };

  static Map<String, double>? lookupEtfWeights(String symbol) =>
      builtInEtfSectorWeights[symbol.trim().toUpperCase()];

  static String? lookupStockSector(String symbol) =>
      builtInStockSectors[symbol.trim().toUpperCase()];
}
