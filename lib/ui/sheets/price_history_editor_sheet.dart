import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/services/market_data_service.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';
import 'package:pistachio/ui/widgets/chart_helpers.dart';

Future<bool?> showPriceHistoryEditorSheet(
  BuildContext context, {
  required Asset asset,
  required String displayTitle,
  required DateTime startDate,
  required double startPrice,
  required double currentPrice,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _PriceHistoryEditorSheet(
      asset: asset,
      displayTitle: displayTitle,
      startDate: startDate,
      startPrice: startPrice,
      currentPrice: currentPrice,
    ),
  );
}

class _PriceAnchor {
  _PriceAnchor({required this.date, required this.price});
  DateTime date;
  double price;
}

/// Fritsch-Carlson monotone cubic Hermite spline evaluator.
/// Produces smooth, natural market curves through every anchor point without
/// overshooting below zero or creating wild loops between uneven date intervals.
class _MonotoneSpline {
  _MonotoneSpline(List<double> xs, List<double> ys)
      : _xs = xs,
        _ys = ys,
        _m = _computeTangents(xs, ys);

  final List<double> _xs;
  final List<double> _ys;
  final List<double> _m;

  static List<double> _computeTangents(List<double> x, List<double> y) {
    final n = x.length;
    if (n <= 1) return List<double>.filled(n, 0);
    final d = List<double>.filled(n - 1, 0);
    for (var i = 0; i < n - 1; i++) {
      final dx = x[i + 1] - x[i];
      d[i] = dx.abs() < 1e-9 ? 0.0 : (y[i + 1] - y[i]) / dx;
    }
    final m = List<double>.filled(n, 0);
    m[0] = d[0];
    m[n - 1] = d[n - 2];
    for (var i = 1; i < n - 1; i++) {
      if (d[i - 1] * d[i] <= 0) {
        m[i] = 0;
      } else {
        final w1 = 2 * (x[i + 1] - x[i]) + (x[i] - x[i - 1]);
        final w2 = (x[i + 1] - x[i]) + 2 * (x[i] - x[i - 1]);
        m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i]);
      }
    }
    for (var i = 0; i < n - 1; i++) {
      if (d[i].abs() < 1e-9) {
        m[i] = 0;
        m[i + 1] = 0;
      } else {
        final alpha = m[i] / d[i];
        final beta = m[i + 1] / d[i];
        final h = math.sqrt(alpha * alpha + beta * beta);
        if (h > 3.0) {
          final t = 3.0 / h;
          m[i] = t * alpha * d[i];
          m[i + 1] = t * beta * d[i];
        }
      }
    }
    return m;
  }

  double evaluate(double qx) {
    final n = _xs.length;
    if (n == 0) return 0;
    if (n == 1 || qx <= _xs.first) return _ys.first;
    if (qx >= _xs.last) return _ys.last;

    var lo = 0;
    var hi = n - 2;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (qx < _xs[mid]) {
        hi = mid - 1;
      } else if (qx > _xs[mid + 1]) {
        lo = mid + 1;
      } else {
        lo = mid;
        break;
      }
    }
    final i = lo.clamp(0, n - 2);
    final h = _xs[i + 1] - _xs[i];
    if (h.abs() < 1e-9) return _ys[i];
    final t = ((qx - _xs[i]) / h).clamp(0.0, 1.0);
    final t2 = t * t;
    final t3 = t2 * t;
    final h00 = 2 * t3 - 3 * t2 + 1;
    final h10 = t3 - 2 * t2 + t;
    final h01 = -2 * t3 + 3 * t2;
    final h11 = t3 - t2;
    final val =
        h00 * _ys[i] + h10 * h * _m[i] + h01 * _ys[i + 1] + h11 * h * _m[i + 1];
    return math.max(0.0, val);
  }
}

class _PriceHistoryEditorSheet extends ConsumerStatefulWidget {
  const _PriceHistoryEditorSheet({
    required this.asset,
    required this.displayTitle,
    required this.startDate,
    required this.startPrice,
    required this.currentPrice,
  });

  final Asset asset;
  final String displayTitle;
  final DateTime startDate;
  final double startPrice; // Cost basis for display reference ONLY (never market value!)
  final double currentPrice;

  @override
  ConsumerState<_PriceHistoryEditorSheet> createState() =>
      _PriceHistoryEditorSheetState();
}

class _PriceHistoryEditorSheetState
    extends ConsumerState<_PriceHistoryEditorSheet> {
  List<_PriceAnchor> _anchors = [];
  bool _loading = true;
  bool _saving = false;
  int? _selectedIndex;
  int? _draggingIndex;
  double _yMaxScale = 100;
  double _yMinScale = 0;

  late DateTime _minDate;
  late DateTime _maxDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _maxDate = DateTime(now.year, now.month, now.day);
    final rawStart = DateTime(
      widget.startDate.year,
      widget.startDate.month,
      widget.startDate.day,
    );
    _minDate = rawStart.isBefore(_maxDate)
        ? rawStart
        : _maxDate.subtract(const Duration(days: 30));
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    final db = ref.read(databaseProvider);
    final sym = widget.asset.symbol.toUpperCase();
    final rows = await (db.select(db.historicalPrices)
          ..where((t) => t.symbol.equals(sym)))
        .get();

    // Prefer user-defined anchors if present; otherwise load real market history
    // (explicitly skipping legacy 'cost_basis' rows since paid price != market value!)
    final manualAnchors =
        rows.where((r) => r.source == 'manual_anchor').toList();
    final sourceRows = manualAnchors.isNotEmpty
        ? manualAnchors
        : rows
            .where((r) =>
                r.source != 'manual_interp' && r.source != 'cost_basis')
            .toList();

    final map = <String, double>{};
    for (final r in sourceRows) {
      final p = double.tryParse(r.closePrice);
      if (p != null && p >= 0) map[r.dateKey] = p;
    }

    final loaded = <_PriceAnchor>[];
    for (final e in map.entries) {
      final dt = DateTime.tryParse(e.key);
      if (dt == null) continue;
      final d = DateTime(dt.year, dt.month, dt.day);
      if (!d.isAfter(_maxDate)) {
        loaded.add(_PriceAnchor(date: d, price: e.value));
      }
    }
    loaded.sort((a, b) => a.date.compareTo(b.date));

    // Seed clean market-value endpoints ONLY if missing — never use costBasis as market value!
    final marketFallback = widget.currentPrice > 0
        ? widget.currentPrice
        : (loaded.isNotEmpty
            ? loaded.last.price
            : (widget.startPrice > 0 ? widget.startPrice : 50.0));
    final endKey = MarketDataService.dateKeyOf(_maxDate);

    if (loaded.isEmpty) {
      loaded.add(_PriceAnchor(date: _minDate, price: marketFallback));
      loaded.add(_PriceAnchor(date: _maxDate, price: marketFallback));
    } else {
      if (MarketDataService.dateKeyOf(loaded.last.date) != endKey) {
        loaded.add(_PriceAnchor(date: _maxDate, price: marketFallback));
      }
      if (loaded.length == 1) {
        loaded.insert(0, _PriceAnchor(date: _minDate, price: loaded.first.price));
      }
    }

    // If there are too many daily API rows (>16), downsample to ~10 editable handles
    if (loaded.length > 16 && manualAnchors.isEmpty) {
      final step = (loaded.length - 1) / 9.0;
      final sampled = <_PriceAnchor>[];
      for (var i = 0; i < 10; i++) {
        sampled.add(loaded[(i * step).round().clamp(0, loaded.length - 1)]);
      }
      loaded
        ..clear()
        ..addAll(sampled);
    }

    loaded.sort((a, b) => a.date.compareTo(b.date));
    if (loaded.first.date.isBefore(_minDate)) {
      _minDate = loaded.first.date;
    } else if (loaded.isNotEmpty) {
      _minDate = loaded.first.date;
    }

    if (mounted) {
      setState(() {
        _anchors = loaded;
        _selectedIndex = loaded.isNotEmpty ? loaded.length - 1 : null;
        _recomputeYBounds();
        _loading = false;
      });
    }
  }

  void _recomputeYBounds() {
    if (_anchors.isEmpty) {
      _yMinScale = 0;
      _yMaxScale = 100;
      return;
    }
    final prices = _anchors.map((a) => a.price).toList();
    final hi = prices.reduce(math.max);
    final lo = prices.reduce(math.min);
    final span = math.max(hi - lo, math.max(hi * 0.28, 16.0));
    _yMinScale = math.max(0.0, lo - span * 0.25);
    _yMaxScale = hi + span * 0.30;
    if (_yMaxScale <= _yMinScale + 1) _yMaxScale = _yMinScale + 20;
  }

  _MonotoneSpline _buildSpline(List<_PriceAnchor> sorted) {
    final origin = sorted.first.date;
    final xs = sorted
        .map((a) => a.date.difference(origin).inDays.toDouble())
        .toList();
    final ys = sorted.map((a) => a.price).toList();
    return _MonotoneSpline(xs, ys);
  }

  double _interpolatedPriceAt(DateTime dt) {
    if (_anchors.isEmpty) return 0;
    final sorted = List<_PriceAnchor>.from(_anchors)
      ..sort((a, b) => a.date.compareTo(b.date));
    final spline = _buildSpline(sorted);
    final x = dt.difference(sorted.first.date).inDays.toDouble();
    return spline.evaluate(x);
  }

  void _fillMonthlyPoints() {
    HapticFeedback.selectionClick();
    final existingKeys =
        _anchors.map((a) => MarketDataService.dateKeyOf(a.date)).toSet();
    final totalDays = _maxDate.difference(_minDate).inDays;
    final stepDays = totalDays > 365
        ? 45
        : totalDays > 120
            ? 30
            : math.max(7, (totalDays / 5).round());

    var cursor = _minDate.add(Duration(days: stepDays));
    var added = 0;
    while (cursor.isBefore(_maxDate.subtract(const Duration(days: 3))) &&
        added < 12) {
      final key = MarketDataService.dateKeyOf(cursor);
      if (!existingKeys.contains(key)) {
        _anchors.add(
          _PriceAnchor(
            date: cursor,
            price: double.parse(
                _interpolatedPriceAt(cursor).toStringAsFixed(2)),
          ),
        );
        existingKeys.add(key);
        added++;
      }
      cursor = cursor.add(Duration(days: stepDays));
    }
    _anchors.sort((a, b) => a.date.compareTo(b.date));
    setState(() => _recomputeYBounds());
  }

  void _nudgeSelectedPrice(double delta) {
    final idx = _selectedIndex;
    if (idx == null || idx < 0 || idx >= _anchors.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      final next = math.max(0.0, _anchors[idx].price + delta);
      _anchors[idx] = _PriceAnchor(
        date: _anchors[idx].date,
        price: double.parse(next.toStringAsFixed(2)),
      );
      _recomputeYBounds();
    });
  }

  Future<void> _addCustomPointDialog() async {
    final midDays = (_maxDate.difference(_minDate).inDays / 2).round();
    var date = _minDate.add(Duration(days: midDays));
    final priceCtrl = TextEditingController(
      text: _interpolatedPriceAt(date).toStringAsFixed(2),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Add Historical Price Point'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: date,
                    firstDate: DateTime(2000, 1, 1),
                    lastDate: _maxDate,
                  );
                  if (picked != null) {
                    setDlg(() => date = DateTime(
                        picked.year, picked.month, picked.day));
                  }
                },
                icon: const Icon(Icons.calendar_today_rounded, size: 16),
                label: Text(DateFormat('MMM d, yyyy').format(date)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: priceCtrl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Market Value (USD)',
                  prefixText: r'$',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final val = double.tryParse(priceCtrl.text.trim());
                if (val != null && val >= 0) {
                  final key = MarketDataService.dateKeyOf(date);
                  setState(() {
                    _anchors.removeWhere(
                        (a) => MarketDataService.dateKeyOf(a.date) == key);
                    _anchors.add(_PriceAnchor(
                      date: date,
                      price: double.parse(val.toStringAsFixed(2)),
                    ));
                    _anchors.sort((a, b) => a.date.compareTo(b.date));
                    _minDate = _anchors.first.date;
                    _selectedIndex = _anchors.indexWhere(
                        (a) => MarketDataService.dateKeyOf(a.date) == key);
                    _recomputeYBounds();
                  });
                }
                Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editAnchorDialog(int idx) async {
    if (idx < 0 || idx >= _anchors.length) return;
    final anchor = _anchors[idx];
    final priceCtrl =
        TextEditingController(text: anchor.price.toStringAsFixed(2));
    var date = anchor.date;
    final isStart = idx == 0;
    final isToday = idx == _anchors.length - 1;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(isStart
              ? 'Start Point · ${DateFormat('MMM d, yyyy').format(date)}'
              : (isToday
                  ? 'Current Market Value'
                  : DateFormat('MMM d, yyyy').format(date))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: priceCtrl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: isStart
                      ? 'Market Value on Start Date (USD)'
                      : (isToday
                          ? 'Current Market Value (USD)'
                          : 'Market Value (USD)'),
                  prefixText: r'$',
                ),
              ),
              if (!isToday) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: date,
                      firstDate: DateTime(2000, 1, 1),
                      lastDate: _maxDate.subtract(const Duration(days: 1)),
                    );
                    if (picked != null) {
                      setDlg(() => date =
                          DateTime(picked.year, picked.month, picked.day));
                    }
                  },
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text(DateFormat('MMM d, yyyy').format(date)),
                ),
              ],
            ],
          ),
          actions: [
            if (!isStart && !isToday)
              TextButton(
                onPressed: () {
                  setState(() {
                    _anchors.removeAt(idx);
                    _selectedIndex =
                        _anchors.isEmpty ? null : math.min(idx, _anchors.length - 1);
                    _recomputeYBounds();
                  });
                  Navigator.pop(ctx);
                },
                child: Text('Delete',
                    style: TextStyle(color: PistachioColors.of(ctx).loss)),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final val = double.tryParse(priceCtrl.text.trim());
                if (val != null && val >= 0) {
                  final targetKey = MarketDataService.dateKeyOf(date);
                  setState(() {
                    _anchors[idx] = _PriceAnchor(
                      date: date,
                      price: double.parse(val.toStringAsFixed(2)),
                    );
                    _anchors.sort((a, b) => a.date.compareTo(b.date));
                    _minDate = _anchors.first.date;
                    _selectedIndex = _anchors.indexWhere(
                        (a) => MarketDataService.dateKeyOf(a.date) == targetKey);
                    _recomputeYBounds();
                  });
                }
                Navigator.pop(ctx);
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveCurve() async {
    if (_anchors.isEmpty) return;
    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      final sym = widget.asset.symbol.toUpperCase();
      final sorted = List<_PriceAnchor>.from(_anchors)
        ..sort((a, b) => a.date.compareTo(b.date));
      final anchorKeys =
          sorted.map((a) => MarketDataService.dateKeyOf(a.date)).toSet();
      final spline = _buildSpline(sorted);

      await db.transaction(() async {
        await (db.delete(db.historicalPrices)
              ..where((t) => t.symbol.equals(sym)))
            .go();

        final firstDay = sorted.first.date;
        final lastDay = sorted.last.date;
        final totalDays = math.max(0, lastDay.difference(firstDay).inDays);

        for (var d = 0; d <= totalDays; d++) {
          final day = firstDay.add(Duration(days: d));
          final key = MarketDataService.dateKeyOf(day);
          final isAnchor = anchorKeys.contains(key);
          final price = spline.evaluate(d.toDouble());
          final dec =
              DecimalUtils.quantize(Decimal.parse(price.toStringAsFixed(4)), 2);

          await db.into(db.historicalPrices).insertOnConflictUpdate(
                HistoricalPricesCompanion.insert(
                  symbol: sym,
                  dateKey: key,
                  closePrice: DecimalUtils.toDbString(dec),
                  currency: Value(widget.asset.currency),
                  source: Value(isAnchor ? 'manual_anchor' : 'manual_interp'),
                ),
              );
        }

        // Update live price quote to match the final point if it's today
        final lastAnchor = sorted.last;
        if (MarketDataService.dateKeyOf(lastAnchor.date) ==
            MarketDataService.dateKeyOf(_maxDate)) {
          final dec = DecimalUtils.quantize(
              Decimal.parse(lastAnchor.price.toStringAsFixed(4)), 2);
          await db.into(db.priceQuotes).insertOnConflictUpdate(
                PriceQuotesCompanion.insert(
                  symbol: sym,
                  price: DecimalUtils.toDbString(dec),
                  currency: Value(widget.asset.currency),
                  previousClose: Value(DecimalUtils.toDbString(dec)),
                  source: const Value('manual_curve'),
                  updatedAt: Value(DateTime.now()),
                ),
              );
        }
      });

      ref.invalidate(netWorthSeriesProvider);
      ref.invalidate(accountNetWorthSeriesProvider);
      ref.invalidate(assetComparisonProvider);
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;
    final activeIdx = _draggingIndex ?? _selectedIndex;
    final activeAnchor = (activeIdx != null &&
            activeIdx >= 0 &&
            activeIdx < _anchors.length)
        ? _anchors[activeIdx]
        : null;

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      maxChildSize: 0.96,
      minChildSize: 0.6,
      expand: false,
      builder: (_, ctrl) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Edit Market Price History',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${widget.displayTitle}${widget.startPrice > 0 ? ' · Paid ${DecimalUtils.formatCurrency(Decimal.parse(widget.startPrice.toStringAsFixed(2)), widget.asset.currency)}' : ''}',
                        style:
                            TextStyle(fontSize: 12, color: pColors.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      controller: ctrl,
                      physics: _draggingIndex != null
                          ? const NeverScrollableScrollPhysics()
                          : null,
                      children: [
                        // Smooth Curve Editor Card
                        CashewCard(
                          padding: const EdgeInsets.fromLTRB(10, 14, 14, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: Text(
                                  activeAnchor != null
                                      ? '${DateFormat('MMM d, yyyy').format(activeAnchor.date)} · ${DecimalUtils.formatCurrency(Decimal.parse(activeAnchor.price.toStringAsFixed(2)), widget.asset.currency)}'
                                      : 'Tap a dot to select · Use buttons below for exact values',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: activeAnchor != null
                                        ? cs.primary
                                        : pColors.textMuted,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              _InteractiveCurveCanvas(
                                anchors: _anchors,
                                minDate: _minDate,
                                maxDate: _maxDate,
                                minY: _yMinScale,
                                maxY: _yMaxScale,
                                currency: widget.asset.currency,
                                selectedIndex: _selectedIndex,
                                draggingIndex: _draggingIndex,
                                lineColor: pColors.gain,
                                gridColor: pColors.divider,
                                textColor: pColors.textMuted,
                                onSelectPoint: (idx) {
                                  HapticFeedback.selectionClick();
                                  setState(() => _selectedIndex = idx);
                                },
                                onDragStart: (idx) {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _selectedIndex = idx;
                                    _draggingIndex = idx;
                                  });
                                },
                                onDragDelta: (idx, deltaPrice) {
                                  setState(() {
                                    final next = math.max(
                                        0.0, _anchors[idx].price + deltaPrice);
                                    _anchors[idx] = _PriceAnchor(
                                      date: _anchors[idx].date,
                                      price: double.parse(
                                          next.toStringAsFixed(2)),
                                    );
                                    if (next > _yMaxScale * 0.94) {
                                      _yMaxScale = next * 1.15;
                                    }
                                    if (next < _yMinScale + (_yMaxScale - _yMinScale) * 0.05 &&
                                        _yMinScale > 0) {
                                      _yMinScale = math.max(0.0, next * 0.85);
                                    }
                                  });
                                },
                                onDragEnd: () {
                                  setState(() {
                                    _draggingIndex = null;
                                    _recomputeYBounds();
                                  });
                                },
                              ),

                              // Precision Fine-Tune Bar for the selected point
                              if (activeAnchor != null && activeIdx != null) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: cs.primary.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color:
                                            cs.primary.withValues(alpha: 0.25)),
                                  ),
                                  child: Row(
                                    children: [
                                      _NudgeChip(
                                        label: '-5',
                                        onTap: () => _nudgeSelectedPrice(-5),
                                      ),
                                      const SizedBox(width: 4),
                                      _NudgeChip(
                                        label: '-1',
                                        onTap: () => _nudgeSelectedPrice(-1),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: InkWell(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          onTap: () =>
                                              _editAnchorDialog(activeIdx),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 4),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    DecimalUtils.formatCurrency(
                                                      Decimal.parse(activeAnchor
                                                          .price
                                                          .toStringAsFixed(2)),
                                                      widget.asset.currency,
                                                    ),
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 14,
                                                      color: cs.primary,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                Icon(Icons.edit_outlined,
                                                    size: 14,
                                                    color: cs.primary),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      _NudgeChip(
                                        label: '+1',
                                        onTap: () => _nudgeSelectedPrice(1),
                                      ),
                                      const SizedBox(width: 4),
                                      _NudgeChip(
                                        label: '+5',
                                        onTap: () => _nudgeSelectedPrice(5),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 8),
                                      ),
                                      onPressed: _addCustomPointDialog,
                                      icon: const Icon(Icons.add_rounded,
                                          size: 16),
                                      label: const Text(
                                        'Point',
                                        maxLines: 1,
                                        softWrap: false,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 8),
                                      ),
                                      onPressed: _fillMonthlyPoints,
                                      child: const Text(
                                        'Monthly',
                                        maxLines: 1,
                                        softWrap: false,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 8),
                                      ),
                                      onPressed: () {
                                        HapticFeedback.selectionClick();
                                        setState(() {
                                          if (_anchors.length > 2) {
                                            _anchors = [
                                              _anchors.first,
                                              _anchors.last,
                                            ];
                                            _selectedIndex = 1;
                                            _recomputeYBounds();
                                          }
                                        });
                                      },
                                      child: const Text(
                                        'Clear Mid',
                                        maxLines: 1,
                                        softWrap: false,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Direct Editable Points List
                        CashewCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Market Price Points (${_anchors.length}) · Tap any row to edit',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: pColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              for (var i = 0; i < _anchors.length; i++)
                                ListTile(
                                  dense: true,
                                  selected: i == _selectedIndex,
                                  selectedTileColor:
                                      cs.primary.withValues(alpha: 0.08),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 8),
                                  leading: Icon(
                                    i == 0
                                        ? Icons.flag_outlined
                                        : (i == _anchors.length - 1
                                            ? Icons.today_rounded
                                            : Icons.circle),
                                    size: i == 0 || i == _anchors.length - 1
                                        ? 18
                                        : 10,
                                    color: i == _selectedIndex
                                        ? cs.primary
                                        : pColors.gain,
                                  ),
                                  title: Text(
                                    DateFormat('MMM d, yyyy')
                                        .format(_anchors[i].date),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: i == 0
                                      ? const Text('Start Market Value')
                                      : (i == _anchors.length - 1
                                          ? const Text('Current Market Value')
                                          : null),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        DecimalUtils.formatCurrency(
                                          Decimal.parse(_anchors[i]
                                              .price
                                              .toStringAsFixed(2)),
                                          widget.asset.currency,
                                        ),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(Icons.edit_outlined,
                                          size: 16, color: pColors.textMuted),
                                    ],
                                  ),
                                  onTap: () {
                                    setState(() => _selectedIndex = i);
                                    _editAnchorDialog(i);
                                  },
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _saveCurve,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Save Price Curve'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NudgeChip extends StatelessWidget {
  const _NudgeChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.primary.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: cs.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _InteractiveCurveCanvas extends StatelessWidget {
  const _InteractiveCurveCanvas({
    required this.anchors,
    required this.minDate,
    required this.maxDate,
    required this.minY,
    required this.maxY,
    required this.currency,
    required this.selectedIndex,
    required this.draggingIndex,
    required this.lineColor,
    required this.gridColor,
    required this.textColor,
    required this.onSelectPoint,
    required this.onDragStart,
    required this.onDragDelta,
    required this.onDragEnd,
  });

  final List<_PriceAnchor> anchors;
  final DateTime minDate;
  final DateTime maxDate;
  final double minY;
  final double maxY;
  final String currency;
  final int? selectedIndex;
  final int? draggingIndex;
  final Color lineColor;
  final Color gridColor;
  final Color textColor;
  final void Function(int idx) onSelectPoint;
  final void Function(int idx) onDragStart;
  final void Function(int idx, double deltaPrice) onDragDelta;
  final VoidCallback onDragEnd;

  static const double _leftPad = 42;
  static const double _rightPad = 14;
  static const double _topPad = 16;
  static const double _bottomPad = 24;

  Offset _toOffset(_PriceAnchor a, Size size) {
    final plotW = math.max(1.0, size.width - _leftPad - _rightPad);
    final plotH = math.max(1.0, size.height - _topPad - _bottomPad);
    final totalDays = math.max(1, maxDate.difference(minDate).inDays);
    final tx = a.date.difference(minDate).inDays / totalDays;
    final ty = ((a.price - minY) / math.max(1e-6, maxY - minY)).clamp(0.0, 1.0);
    return Offset(
      _leftPad + tx * plotW,
      _topPad + (1.0 - ty) * plotH,
    );
  }

  int? _hitTest(Offset pos, Size size) {
    int? best;
    var bestDist = 42.0; // Generous touch target so grabbing existing points is effortless
    for (var i = 0; i < anchors.length; i++) {
      final d = (pos - _toOffset(anchors[i], size)).distance;
      if (d < bestDist) {
        bestDist = d;
        best = i;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 230,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (_, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final plotH = math.max(1.0, size.height - _topPad - _bottomPad);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              final hit = _hitTest(details.localPosition, size);
              if (hit != null) {
                onSelectPoint(hit);
              }
            },
            onVerticalDragStart: (details) {
              final hit = _hitTest(details.localPosition, size);
              if (hit != null) {
                onDragStart(hit);
              }
            },
            onVerticalDragUpdate: (details) {
              if (draggingIndex == null) return;
              // Relative damped delta movement: smooth, predictable, zero sudden jumps!
              final ySpan = math.max(1.0, maxY - minY);
              final deltaPrice = -(details.delta.dy / plotH) * ySpan * 0.75;
              onDragDelta(draggingIndex!, deltaPrice);
            },
            onVerticalDragEnd: (_) => onDragEnd(),
            onVerticalDragCancel: onDragEnd,
            child: CustomPaint(
              size: size,
              painter: _CurvePainter(
                anchors: anchors,
                minDate: minDate,
                maxDate: maxDate,
                minY: minY,
                maxY: maxY,
                currency: currency,
                selectedIndex: selectedIndex,
                draggingIndex: draggingIndex,
                lineColor: lineColor,
                gridColor: gridColor,
                textColor: textColor,
                toOffset: (a) => _toOffset(a, size),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CurvePainter extends CustomPainter {
  _CurvePainter({
    required this.anchors,
    required this.minDate,
    required this.maxDate,
    required this.minY,
    required this.maxY,
    required this.currency,
    required this.selectedIndex,
    required this.draggingIndex,
    required this.lineColor,
    required this.gridColor,
    required this.textColor,
    required this.toOffset,
  });

  final List<_PriceAnchor> anchors;
  final DateTime minDate;
  final DateTime maxDate;
  final double minY;
  final double maxY;
  final String currency;
  final int? selectedIndex;
  final int? draggingIndex;
  final Color lineColor;
  final Color gridColor;
  final Color textColor;
  final Offset Function(_PriceAnchor) toOffset;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = _InteractiveCurveCanvas._leftPad;
    const rightPad = _InteractiveCurveCanvas._rightPad;
    const topPad = _InteractiveCurveCanvas._topPad;
    const bottomPad = _InteractiveCurveCanvas._bottomPad;
    final plotH = size.height - topPad - bottomPad;
    final plotW = size.width - leftPad - rightPad;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.9;

    const ticks = 4;
    for (var i = 0; i <= ticks; i++) {
      final frac = i / ticks;
      final y = topPad + (1.0 - frac) * plotH;
      final val = minY + frac * (maxY - minY);
      canvas.drawLine(
          Offset(leftPad, y), Offset(size.width - rightPad, y), gridPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: formatCompactAxisCurrency(val, currency),
          style: TextStyle(fontSize: 10, color: textColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(2, y - tp.height / 2));
    }

    final dateFmt = DateFormat('MMM yy');
    final midDate = minDate.add(
        Duration(days: (maxDate.difference(minDate).inDays / 2).round()));
    for (final item in [
      (minDate, leftPad),
      (midDate, leftPad + plotW / 2),
      (maxDate, leftPad + plotW),
    ]) {
      final tp = TextPainter(
        text: TextSpan(
          text: dateFmt.format(item.$1),
          style: TextStyle(fontSize: 10, color: textColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = (item.$2 - tp.width / 2)
          .clamp(leftPad, size.width - rightPad - tp.width);
      tp.paint(canvas, Offset(dx, size.height - bottomPad + 6));
    }

    if (anchors.isEmpty) return;

    final pts = anchors.map(toOffset).toList();

    // Sample smooth monotone cubic spline across screen X for both fill & stroke!
    final curvePts = <Offset>[];
    if (anchors.length >= 2) {
      final origin = anchors.first.date;
      final xs = anchors
          .map((a) => a.date.difference(origin).inDays.toDouble())
          .toList();
      final ys = anchors.map((a) => a.price).toList();
      final spline = _MonotoneSpline(xs, ys);
      final totalSpanDays = math.max(1.0, xs.last);
      const samples = 96;
      for (var s = 0; s <= samples; s++) {
        final dayFrac = (s / samples) * totalSpanDays;
        final val = spline.evaluate(dayFrac);
        final dt = origin.add(Duration(milliseconds: (dayFrac * 86400000).round()));
        final totalDays = math.max(1, maxDate.difference(minDate).inDays);
        final tx = (dt.difference(minDate).inMilliseconds / (totalDays * 86400000))
            .clamp(0.0, 1.0);
        final ty =
            ((val - minY) / math.max(1e-6, maxY - minY)).clamp(0.0, 1.0);
        curvePts.add(Offset(
          leftPad + tx * plotW,
          topPad + (1.0 - ty) * plotH,
        ));
      }
    } else {
      curvePts.addAll(pts);
    }

    // Gradient fill under smooth curve
    final fillPath = Path()..moveTo(curvePts.first.dx, topPad + plotH);
    for (final p in curvePts) {
      fillPath.lineTo(p.dx, p.dy);
    }
    fillPath
      ..lineTo(curvePts.last.dx, topPad + plotH)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.25),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(leftPad, topPad, plotW, plotH));
    canvas.drawPath(fillPath, fillPaint);

    // Smooth curved stroke
    final linePath = Path()..moveTo(curvePts.first.dx, curvePts.first.dy);
    for (var i = 1; i < curvePts.length; i++) {
      linePath.lineTo(curvePts[i].dx, curvePts[i].dy);
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = lineColor
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Anchor handles
    for (var i = 0; i < pts.length; i++) {
      final isDragging = i == draggingIndex;
      final isSelected = i == selectedIndex;
      if (isDragging || isSelected) {
        canvas.drawCircle(
          pts[i],
          isDragging ? 16 : 13,
          Paint()..color = lineColor.withValues(alpha: isDragging ? 0.30 : 0.20),
        );
      }
      canvas.drawCircle(
        pts[i],
        (isDragging || isSelected) ? 8.0 : 6.0,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        pts[i],
        (isDragging || isSelected) ? 6.0 : 4.4,
        Paint()..color = lineColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CurvePainter oldDelegate) => true;
}
