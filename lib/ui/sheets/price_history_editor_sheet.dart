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
  final double startPrice;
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
  int? _draggingIndex;
  double _yMaxScale = 100;
  double _yMinScale = 0;

  late final DateTime _minDate;
  late final DateTime _maxDate;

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

    // Prefer user-defined anchors if present; otherwise load non-interpolated points
    final manualAnchors =
        rows.where((r) => r.source == 'manual_anchor').toList();
    final sourceRows = manualAnchors.isNotEmpty
        ? manualAnchors
        : rows.where((r) => r.source != 'manual_interp').toList();

    final map = <String, double>{};
    for (final r in sourceRows) {
      final p = double.tryParse(r.closePrice);
      if (p != null && p >= 0) map[r.dateKey] = p;
    }

    final startKey = MarketDataService.dateKeyOf(_minDate);
    final endKey = MarketDataService.dateKeyOf(_maxDate);
    final fallbackStart = widget.startPrice > 0
        ? widget.startPrice
        : (widget.currentPrice > 0 ? widget.currentPrice : 50.0);
    final fallbackEnd = widget.currentPrice > 0
        ? widget.currentPrice
        : fallbackStart;

    map.putIfAbsent(startKey, () => fallbackStart);
    map.putIfAbsent(endKey, () => fallbackEnd);

    final loaded = <_PriceAnchor>[];
    for (final e in map.entries) {
      final dt = DateTime.tryParse(e.key);
      if (dt == null) continue;
      final d = DateTime(dt.year, dt.month, dt.day);
      if (!d.isBefore(_minDate) && !d.isAfter(_maxDate)) {
        loaded.add(_PriceAnchor(date: d, price: e.value));
      }
    }
    loaded.sort((a, b) => a.date.compareTo(b.date));

    // If there are too many daily API rows (>16), downsample to ~8 editable handles
    if (loaded.length > 16 && manualAnchors.isEmpty) {
      final step = (loaded.length - 1) / 7.0;
      final sampled = <_PriceAnchor>[];
      for (var i = 0; i < 8; i++) {
        sampled.add(loaded[(i * step).round().clamp(0, loaded.length - 1)]);
      }
      loaded
        ..clear()
        ..addAll(sampled);
    }

    if (mounted) {
      setState(() {
        _anchors = loaded;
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
    final span = math.max(hi - lo, math.max(hi * 0.4, 20.0));
    _yMinScale = math.max(0.0, lo - span * 0.35);
    _yMaxScale = hi + span * 0.45;
    if (_yMaxScale <= _yMinScale + 1) _yMaxScale = _yMinScale + 20;
  }

  double _interpolatedPriceAt(DateTime dt) {
    if (_anchors.isEmpty) return 0;
    if (!dt.isAfter(_anchors.first.date)) return _anchors.first.price;
    if (!dt.isBefore(_anchors.last.date)) return _anchors.last.price;
    for (var i = 0; i < _anchors.length - 1; i++) {
      final a = _anchors[i];
      final b = _anchors[i + 1];
      if (!dt.isBefore(a.date) && !dt.isAfter(b.date)) {
        final totalDays = math.max(1, b.date.difference(a.date).inDays);
        final elapsed = dt.difference(a.date).inDays;
        final t = elapsed / totalDays;
        return a.price + (b.price - a.price) * t;
      }
    }
    return _anchors.last.price;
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
                    _anchors.add(_PriceAnchor(date: date, price: val));
                    _anchors.sort((a, b) => a.date.compareTo(b.date));
                    if (date.isBefore(_minDate)) _minDate = date;
                    _recomputeYBounds();
                  });
                }
                Navigator.pop(ctx);
              },
              child: const Text('Add Point'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editAnchorDialog(int idx) async {
    final anchor = _anchors[idx];
    final priceCtrl =
        TextEditingController(text: anchor.price.toStringAsFixed(2));
    var date = anchor.date;
    final isStart = idx == 0;
    final isToday = idx == _anchors.length - 1;

    final updated = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(isStart
              ? 'Start Point · ${DateFormat('MMM d, yyyy').format(date)}'
              : (isToday
                  ? 'Current Value (Today)'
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
                          : 'Price (USD)'),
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
                      firstDate: isStart
                          ? DateTime(2000, 1, 1)
                          : _minDate.add(const Duration(days: 1)),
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
                    _recomputeYBounds();
                  });
                  Navigator.pop(ctx, false);
                },
                child: Text('Delete',
                    style: TextStyle(color: PistachioColors.of(ctx).loss)),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final val = double.tryParse(priceCtrl.text.trim());
                if (val != null && val >= 0) {
                  setState(() {
                    _anchors[idx] = _PriceAnchor(date: date, price: val);
                    _anchors.sort((a, b) => a.date.compareTo(b.date));
                    _minDate = _anchors.first.date;
                    _recomputeYBounds();
                  });
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (updated == true && mounted) setState(() {});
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

      await db.transaction(() async {
        // Clear old history in [minDate..maxDate] for this asset so the new
        // drawn curve replaces flat steps cleanly!
        await (db.delete(db.historicalPrices)
              ..where((t) => t.symbol.equals(sym)))
            .go();

        // Linearly interpolate daily closes between consecutive anchors so
        // Net Worth, Account Detail, and Asset Comparison all render smoothly!
        final firstDay = sorted.first.date;
        final lastDay = sorted.last.date;
        final totalDays = math.max(0, lastDay.difference(firstDay).inDays);

        for (var d = 0; d <= totalDays; d++) {
          final day = firstDay.add(Duration(days: d));
          final key = MarketDataService.dateKeyOf(day);
          final isAnchor = anchorKeys.contains(key);
          final price = _interpolatedPriceAt(day);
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

        // Also update live price quote to match the final point if it's today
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
    final activeAnchor = (_draggingIndex != null &&
            _draggingIndex! >= 0 &&
            _draggingIndex! < _anchors.length)
        ? _anchors[_draggingIndex!]
        : null;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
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
                        'Edit Price History',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        widget.displayTitle,
                        style:
                            TextStyle(fontSize: 12.5, color: pColors.textMuted),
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
                      children: [
                        // Interactive Draggable Curve Card
                        CashewCard(
                          padding: const EdgeInsets.fromLTRB(10, 14, 14, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        activeAnchor != null
                                            ? '${DateFormat('MMM d, yyyy').format(activeAnchor.date)} · ${DecimalUtils.formatCurrency(Decimal.parse(activeAnchor.price.toStringAsFixed(2)), widget.asset.currency)}'
                                            : 'Tap graph to add point · Drag dots up/down',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                          color: activeAnchor != null
                                              ? cs.primary
                                              : pColors.textMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              _InteractiveCurveCanvas(
                                anchors: _anchors,
                                minDate: _minDate,
                                maxDate: _maxDate,
                                minY: _yMinScale,
                                maxY: _yMaxScale,
                                currency: widget.asset.currency,
                                activeIndex: _draggingIndex,
                                lineColor: pColors.gain,
                                gridColor: pColors.divider,
                                textColor: pColors.textMuted,
                                onDragStart: (idx) {
                                  HapticFeedback.selectionClick();
                                  setState(() => _draggingIndex = idx);
                                },
                                onDragUpdate: (idx, newPrice, newDate) {
                                  setState(() {
                                    final isEnd =
                                        idx == 0 || idx == _anchors.length - 1;
                                    _anchors[idx].price =
                                        double.parse(newPrice.toStringAsFixed(2));
                                    if (!isEnd && newDate != null) {
                                      final prevD = _anchors[idx - 1]
                                          .date
                                          .add(const Duration(days: 1));
                                      final nextD = _anchors[idx + 1]
                                          .date
                                          .subtract(const Duration(days: 1));
                                      if (!newDate.isBefore(prevD) &&
                                          !newDate.isAfter(nextD)) {
                                        _anchors[idx].date = newDate;
                                      }
                                    }
                                    // Smoothly expand Y ceiling if dragged near top
                                    if (newPrice > _yMaxScale * 0.94) {
                                      _yMaxScale = newPrice * 1.25;
                                    }
                                  });
                                },
                                onDragEnd: () {
                                  setState(() {
                                    _draggingIndex = null;
                                    _recomputeYBounds();
                                  });
                                },
                                onTapAdd: (date, price) {
                                  HapticFeedback.lightImpact();
                                  setState(() {
                                    _anchors.add(_PriceAnchor(
                                      date: date,
                                      price: double.parse(
                                          price.toStringAsFixed(2)),
                                    ));
                                    _anchors.sort(
                                        (a, b) => a.date.compareTo(b.date));
                                    _recomputeYBounds();
                                  });
                                },
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: _addCustomPointDialog,
                                      icon: const Icon(Icons.add_rounded,
                                          size: 17),
                                      label: const Text('Add Point'),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    onPressed: _fillMonthlyPoints,
                                    child: const Text('Monthly'),
                                  ),
                                  const SizedBox(width: 6),
                                  OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      setState(() {
                                        if (_anchors.length > 2) {
                                          _anchors = [
                                            _anchors.first,
                                            _anchors.last,
                                          ];
                                          _recomputeYBounds();
                                        }
                                      });
                                    },
                                    child: const Text('Clear Mid'),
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
                                'Price Points (${_anchors.length}) · Tap to type exact value',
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
                                  contentPadding: EdgeInsets.zero,
                                  leading: Icon(
                                    i == 0
                                        ? Icons.flag_outlined
                                        : (i == _anchors.length - 1
                                            ? Icons.today_rounded
                                            : Icons.circle),
                                    size: i == 0 || i == _anchors.length - 1
                                        ? 18
                                        : 10,
                                    color: pColors.gain,
                                  ),
                                  title: Text(
                                    DateFormat('MMM d, yyyy')
                                        .format(_anchors[i].date),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: i == 0
                                      ? const Text('Start / Purchase Date')
                                      : (i == _anchors.length - 1
                                          ? const Text('Current Value (Today)')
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
                                  onTap: () => _editAnchorDialog(i),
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

class _InteractiveCurveCanvas extends StatelessWidget {
  const _InteractiveCurveCanvas({
    required this.anchors,
    required this.minDate,
    required this.maxDate,
    required this.minY,
    required this.maxY,
    required this.currency,
    required this.activeIndex,
    required this.lineColor,
    required this.gridColor,
    required this.textColor,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.onTapAdd,
  });

  final List<_PriceAnchor> anchors;
  final DateTime minDate;
  final DateTime maxDate;
  final double minY;
  final double maxY;
  final String currency;
  final int? activeIndex;
  final Color lineColor;
  final Color gridColor;
  final Color textColor;
  final void Function(int idx) onDragStart;
  final void Function(int idx, double newPrice, DateTime? newDate) onDragUpdate;
  final VoidCallback onDragEnd;
  final void Function(DateTime date, double price) onTapAdd;

  static const double _leftPad = 42;
  static const double _rightPad = 14;
  static const double _topPad = 14;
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

  ({DateTime date, double price}) _fromOffset(Offset pos, Size size) {
    final plotW = math.max(1.0, size.width - _leftPad - _rightPad);
    final plotH = math.max(1.0, size.height - _topPad - _bottomPad);
    final totalDays = math.max(1, maxDate.difference(minDate).inDays);
    final tx = ((pos.dx - _leftPad) / plotW).clamp(0.0, 1.0);
    final ty = (1.0 - ((pos.dy - _topPad) / plotH)).clamp(0.0, 1.0);
    final dayOffset = (tx * totalDays).round().clamp(0, totalDays);
    final price = math.max(0.0, minY + ty * (maxY - minY));
    return (date: minDate.add(Duration(days: dayOffset)), price: price);
  }

  int? _hitTest(Offset pos, Size size) {
    int? best;
    var bestDist = 30.0;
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
      height: 235,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (_, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              final hit = _hitTest(details.localPosition, size);
              if (hit != null) return;
              final mapped = _fromOffset(details.localPosition, size);
              if (mapped.date.isAfter(minDate) &&
                  mapped.date.isBefore(maxDate)) {
                onTapAdd(mapped.date, mapped.price);
              }
            },
            onPanStart: (details) {
              final hit = _hitTest(details.localPosition, size);
              if (hit != null) {
                onDragStart(hit);
              }
            },
            onPanUpdate: (details) {
              if (activeIndex == null) return;
              final mapped = _fromOffset(details.localPosition, size);
              onDragUpdate(activeIndex!, mapped.price, mapped.date);
            },
            onPanEnd: (_) => onDragEnd(),
            onPanCancel: onDragEnd,
            child: CustomPaint(
              size: size,
              painter: _CurvePainter(
                anchors: anchors,
                minDate: minDate,
                maxDate: maxDate,
                minY: minY,
                maxY: maxY,
                currency: currency,
                activeIndex: activeIndex,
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
    required this.activeIndex,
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
  final int? activeIndex;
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

    // 4 horizontal gridlines + flush-left Y-axis labels
    const ticks = 4;
    for (var i = 0; i <= ticks; i++) {
      final frac = i / ticks;
      final y = topPad + (1.0 - frac) * plotH;
      final val = minY + frac * (maxY - minY);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width - rightPad, y), gridPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: formatCompactAxisCurrency(val, currency),
          style: TextStyle(fontSize: 10, color: textColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(2, y - tp.height / 2));
    }

    // Start, middle, end X-axis date labels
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

    // Gradient fill under curve
    final fillPath = Path()..moveTo(pts.first.dx, topPad + plotH);
    for (final p in pts) {
      fillPath.lineTo(p.dx, p.dy);
    }
    fillPath
      ..lineTo(pts.last.dx, topPad + plotH)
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

    // Connecting curve line
    final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      linePath.lineTo(pts[i].dx, pts[i].dy);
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

    // Draggable point handles
    for (var i = 0; i < pts.length; i++) {
      final isActive = i == activeIndex;
      if (isActive) {
        canvas.drawCircle(
          pts[i],
          15,
          Paint()..color = lineColor.withValues(alpha: 0.22),
        );
      }
      canvas.drawCircle(
        pts[i],
        isActive ? 8.5 : 6.5,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        pts[i],
        isActive ? 6.5 : 4.8,
        Paint()..color = lineColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CurvePainter oldDelegate) => true;
}
