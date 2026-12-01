<div align="center">
  <img src="assets/images/pistachio_logo.png" alt="Pistachio Logo" width="110" />
  <h1>Pistachio</h1>
  <p><strong>A local-first Android investment portfolio tracker with no cloud logins, zero subscriptions, and a relaxing, yet useful interface.</strong></p>

  <p>
    <a href="https://github.com/ButterMyGit/pistachio/releases"><img src="https://img.shields.io/github/v/release/ButterMyGit/pistachio?style=for-the-badge&color=63A355&label=Release" alt="Latest Release" /></a>
    <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" /></a>
    <img src="https://img.shields.io/badge/Platform-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android" />
    <img src="https://img.shields.io/badge/Storage-Local%20SQLite-003B57?style=for-the-badge&logo=sqlite&logoColor=white" alt="Local SQLite" />
    <img src="https://img.shields.io/badge/Telemetry-Zero-26A69A?style=for-the-badge" alt="Zero Telemetry" />
    <a href="https://apps.obtainium.imranr.dev/redirect?r=obtainium://app/%7B%22id%22%3A%22com.pistachio.portfolio%22%2C%22url%22%3A%22https%3A%2F%2Fgithub.com%2FButterMyGit%2Fpistachio%22%2C%22author%22%3A%22ButterMyGit%22%2C%22name%22%3A%22Pistachio%22%7D"><img src="https://img.shields.io/badge/Obtainium-Ready-5C6BC0?style=for-the-badge" alt="Obtainium Ready" /></a>
    <a href="NOTICE"><img src="https://img.shields.io/badge/License-GPL--3.0-blue?style=for-the-badge" alt="License GPL-3.0" /></a>
  </p>
</div>

---

Pistachio combines the warm, tactile Material You feel of [Cashew](https://github.com/jameskokoska/Cashew) with an interface suitable for double-entry investment ledgers. All of your data stays in an on-device SQLite database you own and can back up anytime, and no data is collected.

## Screenshots

<p align="center">
  <img src="docs/screenshots/1_home.jpg" width="30%" alt="Home & Net Worth" />
  <img src="docs/screenshots/2_asset_classes.jpg" width="30%" alt="Asset Classes & Recent Transactions" />
  <img src="docs/screenshots/3_analytics_networth.jpg" width="30%" alt="Historical Net Worth & Metrics" />
</p>
<p align="center">
  <img src="docs/screenshots/4_compare_assets.jpg" width="30%" alt="Compare Asset Performance" />
  <img src="docs/screenshots/5_portfolio_breakdown.jpg" width="30%" alt="Portfolio Breakdown & ETF Look-Through Sectors" />
  <img src="docs/screenshots/6_transactions.jpg" width="30%" alt="Monthly Transactions Ledger" />
</p>

<p align="center"><em>Captured in AMOLED Dark Mode using the built-in offline <strong>Demo Portfolio</strong> (More → Try Demo Portfolio).</em></p>

---

## Key Features

- **100% Local-First & Private**: Everything lives on-device in SQLite (Drift). There are no cloud sign-ups, no analytics SDKs, or subscriptions. Includes 1-tap **Privacy Blur Mode** and **Biometric / PIN Lock**.
- **Built-in Demo Mode**: Test-drive a realistic 14-month multi-asset portfolio (ETFs, stocks, crypto, physical gold, dividends, tags) offline with 1 tap — safely stashes and restores your real portfolio automatically.
- **Zero-Dust Exact-Decimal Double-Entry Ledger**: Arbitrary-precision `Decimal` / `Rational` accounting stored as exact strings with quantized minor-unit cash legs and FIFO / Average Cost / Specific Lot cost basis.
- **Multi-Asset & Multi-Currency**: Track **Stocks & ETFs**, **Crypto**, **Physical Precious Metals** (weight, purity/karat, spot melt value & dealer premium), **Multi-Currency Cash**, and optional opt-in **Collectibles** — with separated Native Asset P&L vs. FX Currency Impact. (I love Pokémon, what can I say? You can turn it on in the Advanced settings).
- **Interactive Analytics**:
  - Press-and-drag scrubbing on **Historical Net Worth vs. Net Invested** (`1W`, `1M`, `3M`, `YTD`, `1Y`, `ALL`) with market-only TWR & XIRR.
  - **Searchable Asset Performance Comparison** across up to 6 holdings at once.
  - **Portfolio Breakdown** donut by Asset Class, **ETF Look-Through GICS Sectors**, Account, Currency, and custom Tags.
  - Customizable Home & Analytics section ordering.
- **Brokerage & Exchange Importers**: Wealthfolio ZIP, Charles Schwab CSV, Robinhood Activity CSV, Kraken Ledgers/Trades CSV (with multi-leg `refid` pairing), and Generic CSV column mapper with SHA-256 deduplication. More to come soon!
- **Zero-Config Free Market Feeds**: Yahoo Finance, Kraken, ECB (Frankfurter) historical & live FX, Gold-API spot prices, plus automatic ex-dividend & split detection.
- **Portable Backups**: Export/restore consistent `.sqlite` snapshots (save locally or share directly to Drive, Nextcloud, Proton Drive, or Syncthing) and export human-readable JSON — 100% pure FOSS with zero proprietary Google Play Services SDKs.

---

## Installation

### Option 1: Obtainium (Recommended for Auto-Updates)

<a href="https://apps.obtainium.imranr.dev/redirect?r=obtainium://app/%7B%22id%22%3A%22com.pistachio.portfolio%22%2C%22url%22%3A%22https%3A%2F%2Fgithub.com%2FButterMyGit%2Fpistachio%22%2C%22author%22%3A%22ButterMyGit%22%2C%22name%22%3A%22Pistachio%22%7D">
  <img src="docs/badge_obtainium.png" alt="Get it on Obtainium" height="54" />
</a>

Or add manually in [Obtainium](https://github.com/ImranR98/Obtainium): tap **Add App**, paste `https://github.com/ButterMyGit/pistachio`, and tap **Add** → **Install**. Obtainium automatically tracks new signed GitHub Releases and verifies APK updates.

### Option 2: Direct APK Download
Download the latest `Pistachio-vX.Y.Z-arm64.apk` from the [GitHub Releases](https://github.com/ButterMyGit/pistachio/releases) page and install it on Android.

**Release Signing Certificate (SHA-256):**
```text
87:74:0B:EA:D5:86:D2:85:BD:92:AC:6C:67:32:6D:8C:FD:4E:F4:24:52:79:DC:E0:EA:F6:A1:C9:A7:C3:D1:1F
```

---

## Building from Source

```bash
git clone https://github.com/ButterMyGit/pistachio.git
cd pistachio
flutter pub get
flutter test
flutter build apk --release --target-platform android-arm64
```

---

## Credits & Attribution

- Built by [ButterMyGit](https://github.com/ButterMyGit) with 
- UI design language, icons, and typography inspired by **[Cashew](https://github.com/jameskokoska/Cashew)** (GPL-3.0). See [NOTICE](NOTICE) for full asset attributions.
- Portfolio accounting & analytics concepts inspired by **[Wealthfolio](https://github.com/afadil/wealthfolio)**.
