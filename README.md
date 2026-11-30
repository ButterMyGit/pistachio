<div align="center">
  <img src="assets/images/pistachio_logo.png" alt="Pistachio Logo" width="110" />
  <h1>Pistachio</h1>
  <p><strong>A calm, local-first Android investment portfolio tracker — zero accounts, zero subscriptions, exact-decimal math.</strong></p>

  <p>
    <a href="https://github.com/ButterMyGit/pistachio/releases"><img src="https://img.shields.io/github/v/release/ButterMyGit/pistachio?style=for-the-badge&color=63A355&label=Release" alt="Latest Release" /></a>
    <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" /></a>
    <img src="https://img.shields.io/badge/Platform-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android" />
    <img src="https://img.shields.io/badge/Storage-Local%20SQLite-003B57?style=for-the-badge&logo=sqlite&logoColor=white" alt="Local SQLite" />
    <img src="https://img.shields.io/badge/Telemetry-Zero-26A69A?style=for-the-badge" alt="Zero Telemetry" />
    <a href="https://github.com/ImranR98/Obtainium"><img src="https://img.shields.io/badge/Obtainium-Ready-5C6BC0?style=for-the-badge" alt="Obtainium Ready" /></a>
    <a href="NOTICE"><img src="https://img.shields.io/badge/License-GPL--3.0-blue?style=for-the-badge" alt="License GPL-3.0" /></a>
  </p>
</div>

---

Pistachio combines the warm, tactile Material You feel of [Cashew](https://github.com/jameskokoska/Cashew) with a serious, exact-decimal double-entry investment ledger inspired by [Wealthfolio](https://github.com/afadil/wealthfolio). All data stays in an on-device SQLite database you own and can back up anytime.

## Screenshots

<!-- Drop your Demo Mode screenshots into docs/screenshots/ and uncomment below!
<p align="center">
  <img src="docs/screenshots/home.png" width="22%" alt="Home" />
  <img src="docs/screenshots/analytics.png" width="22%" alt="Analytics" />
  <img src="docs/screenshots/transactions.png" width="22%" alt="Transactions" />
  <img src="docs/screenshots/account.png" width="22%" alt="Account Detail" />
</p>
-->
*Screenshots coming soon — try the built-in **Demo Portfolio** on first launch or under **More → Try Demo Portfolio** to explore live charts offline.*

---

## Key Features

- **100% Local-First & Private**: Everything lives on-device in SQLite (Drift). No cloud sign-up, no analytics SDKs, no subscriptions. Includes 1-tap **Privacy Blur Mode** and **Biometric / PIN Lock**.
- **Built-in Demo Mode**: Test-drive a realistic 14-month multi-asset portfolio (ETFs, stocks, crypto, physical gold, dividends, tags) offline with 1 tap — safely stashes and restores your real portfolio automatically.
- **Zero-Dust Exact-Decimal Double-Entry Ledger**: Arbitrary-precision `Decimal` / `Rational` accounting stored as exact strings with quantized minor-unit cash legs and FIFO / Average Cost / Specific Lot cost basis.
- **Multi-Asset & Multi-Currency**: Track **Stocks & ETFs**, **Crypto**, **Physical Precious Metals** (weight, purity/karat, spot melt value & dealer premium), **Multi-Currency Cash**, and optional opt-in **Collectibles** — with separated Native Asset P&L vs. FX Currency Impact.
- **Interactive Analytics**:
  - Press-and-drag scrubbing on **Historical Net Worth vs. Net Invested** (`1W`, `1M`, `3M`, `YTD`, `1Y`, `ALL`) with market-only TWR & XIRR.
  - **Searchable Asset Performance Comparison** across up to 6 holdings at once.
  - **Portfolio Breakdown** donut by Asset Class, **ETF Look-Through GICS Sectors**, Account, Currency, and custom Tags.
  - Customizable Home & Analytics section ordering.
- **Brokerage & Exchange Importers**: Wealthfolio ZIP, Charles Schwab CSV, Robinhood Activity CSV, Kraken Ledgers/Trades CSV (with multi-leg `refid` pairing), and Generic CSV column mapper with SHA-256 deduplication.
- **Zero-Config Free Market Feeds**: Yahoo Finance, Kraken, ECB (Frankfurter) historical & live FX, Gold-API spot prices, plus automatic ex-dividend & split detection.
- **Portable Backups**: Export/restore consistent `.sqlite` snapshots, export human-readable JSON, or optionally sync to your personal Google Drive `appDataFolder`.

---

## Installation

### Option 1: Obtainium (Recommended for Auto-Updates)
1. Install [Obtainium](https://github.com/ImranR98/Obtainium).
2. Tap **Add App** and paste:
   ```text
   https://github.com/ButterMyGit/pistachio
   ```
3. Tap **Add** → **Install**. Obtainium will automatically track new GitHub Releases and verify APK updates.

### Option 2: Direct APK Download
Download the latest `Pistachio-vX.Y.Z-arm64.apk` from the [GitHub Releases](https://github.com/ButterMyGit/pistachio/releases) page and install it on Android.

---

## Building from Source

```bash
git clone https://github.com/ButterMyGit/pistachio.git
cd pistachio
flutter pub get
flutter test
flutter build apk --release --target-platform android-arm64
```

### Optional: Google Drive Backup Sync
If you compile your own APK and want optional Google Drive `appDataFolder` backup sync:
1. Create a project in [Google Cloud Console](https://console.cloud.google.com/) and enable the **Google Drive API**.
2. Create an **Android OAuth 2.0 Client ID** for package `com.pistachio.portfolio` with your signing key's SHA-1 fingerprint.
3. Configure the OAuth consent screen and add your Google account as a test user.

---

## Credits & Attribution

- UI design language, icons, and typography inspired by **[Cashew](https://github.com/jameskokoska/Cashew)** (GPL-3.0). See [NOTICE](NOTICE) for full asset attributions.
- Portfolio accounting & analytics concepts inspired by **[Wealthfolio](https://github.com/afadil/wealthfolio)**.
