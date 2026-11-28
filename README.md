# Pistachio

A personal, local-first Android investment portfolio tracker inspired by [Cashew](https://github.com/jameskokoska/Cashew).

## Features
- **Cashew-Faithful Material You UI**: 4-tab layout (`Home`, `Activities`, `Analytics`, `More`), floating `+` quick-entry bottom sheet, pastel account cards, Light/Dark/AMOLED themes, Cashew icons & typography, biometric lock, and 1-tap Privacy Blur mode.
- **Zero-Dust Exact-Decimal Double-Entry Ledger**: Uses arbitrary-precision `Decimal` / `Rational` math stored as exact text strings in SQLite (Drift) with authoritative minor-unit quantized cash legs and a strict non-negative cash guard (plus 1-tap shortfall deposit helper) to eliminate `$0.00` fractional rounding dust.
- **Multi-Asset, Multi-Currency Accounts & Custom Categories**: Any account can hold multiple cash currencies and asset classes (`Equities & Funds`, `Precious Metals`, `Digital Assets`, `Cash`) tagged with custom Cashew-style categories.
- **Configurable Cost Basis & Separated FX Impact**: FIFO (default), Average Cost, and Specific Lot accounting per account; separates native asset P&L from FX currency impact.
- **Physical Precious Metals**: Weight (`oz t`, `g`, `kg`), purity/fineness presets (`.9999`, `22k`, `.925`, `90% coin`, custom), live spot melt valuation, and dealer premium tracking.
- **Auto-Dividends & Splits**: Detects ex-dividend & split events against historical holdings and either auto-posts (with per-asset/account tax % & DRIP) or queues them in a Cashew-style Pending Inbox.
- **Historical Net Worth & Look-Through Sectors**: Reconstructs daily historical net worth overlaid with Net Invested, TWR, and XIRR, plus ETF look-through GICS sector weightings.
- **Brokerage & Exchange Importers**: Charles Schwab CSV, Robinhood Activity CSV, Kraken Ledgers/Trades CSV (with multi-leg `refid` pairing), optional read-only Kraken API sync, and a Generic CSV column mapper with idempotent SHA-256 deduplication.
- **Local Backup & Google Drive AppData Sync**: Export/restore SQLite & JSON locally or sync snapshots to Google Drive `appDataFolder`.

## Google Drive Backup Setup (Optional)
To enable Google Drive backup sync on your personal sideloaded Android APK:
1. Create a personal project in [Google Cloud Console](https://console.cloud.google.com/) and enable the **Google Drive API**.
2. Create an **Android OAuth 2.0 Client ID** with package name `com.pistachio.portfolio` and your signing key's SHA-1 fingerprint.
3. Configure the OAuth consent screen (External → Testing, add your Gmail as a Test User).

## Attribution
See [NOTICE](NOTICE) for Cashew (GPL-3.0) asset and design token attributions.
