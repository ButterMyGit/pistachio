import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';

class LayoutSectionSpec {
  const LayoutSectionSpec({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
}

class LayoutEditorResult {
  const LayoutEditorResult({
    required this.order,
    required this.hidden,
  });

  final List<String> order;
  final Set<String> hidden;
}

Future<LayoutEditorResult?> showLayoutEditorSheet(
  BuildContext context, {
  required String title,
  required List<LayoutSectionSpec> specs,
  required List<String> currentOrder,
  required Set<String> currentHidden,
}) {
  return showModalBottomSheet<LayoutEditorResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _LayoutEditorSheet(
      title: title,
      specs: specs,
      currentOrder: currentOrder,
      currentHidden: currentHidden,
    ),
  );
}

class _LayoutEditorSheet extends StatefulWidget {
  const _LayoutEditorSheet({
    required this.title,
    required this.specs,
    required this.currentOrder,
    required this.currentHidden,
  });

  final String title;
  final List<LayoutSectionSpec> specs;
  final List<String> currentOrder;
  final Set<String> currentHidden;

  @override
  State<_LayoutEditorSheet> createState() => _LayoutEditorSheetState();
}

class _LayoutEditorSheetState extends State<_LayoutEditorSheet> {
  late List<String> _activeIds;
  late List<String> _hiddenIds;
  late Map<String, LayoutSectionSpec> _specById;

  @override
  void initState() {
    super.initState();
    _specById = {for (final s in widget.specs) s.id: s};
    final validOrder = <String>[];
    for (final id in widget.currentOrder) {
      if (_specById.containsKey(id) && !validOrder.contains(id)) {
        validOrder.add(id);
      }
    }
    for (final s in widget.specs) {
      if (!validOrder.contains(s.id)) validOrder.add(s.id);
    }
    _activeIds =
        validOrder.where((id) => !widget.currentHidden.contains(id)).toList();
    _hiddenIds =
        validOrder.where((id) => widget.currentHidden.contains(id)).toList();
  }

  void _resetDefault() {
    HapticFeedback.selectionClick();
    setState(() {
      _activeIds = widget.specs.map((s) => s.id).toList();
      _hiddenIds = [];
    });
  }

  void _hideSection(String id) {
    if (_activeIds.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keep at least one section visible.')),
      );
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _activeIds.remove(id);
      if (!_hiddenIds.contains(id)) _hiddenIds.add(id);
    });
  }

  void _restoreSection(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      _hiddenIds.remove(id);
      if (!_activeIds.contains(id)) _activeIds.add(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.76,
      maxChildSize: 0.92,
      minChildSize: 0.48,
      expand: false,
      builder: (_, ctrl) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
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
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton(
                  onPressed: _resetDefault,
                  child: const Text('Reset'),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              'Drag handles to reorder visible sections, or remove sections you do not need.',
              style: TextStyle(fontSize: 12.5, color: pColors.textMuted),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                controller: ctrl,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                    child: Text(
                      'Visible Sections (${_activeIds.length})',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: pColors.textMuted,
                      ),
                    ),
                  ),
                  ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    itemCount: _activeIds.length,
                    onReorder: (oldIndex, newIndex) {
                      HapticFeedback.selectionClick();
                      setState(() {
                        var target = newIndex;
                        if (target > oldIndex) target -= 1;
                        final item = _activeIds.removeAt(oldIndex);
                        _activeIds.insert(target, item);
                      });
                    },
                    itemBuilder: (_, idx) {
                      final id = _activeIds[idx];
                      final spec = _specById[id]!;
                      return Padding(
                        key: ValueKey('active_$id'),
                        padding: const EdgeInsets.only(bottom: 8),
                        child: CashewCard(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          child: Row(
                            children: [
                              ReorderableDragStartListener(
                                index: idx,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 10),
                                  child: Icon(Icons.drag_handle_rounded,
                                      color: pColors.textMuted),
                                ),
                              ),
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: cs.primary.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(spec.icon,
                                    color: cs.primary, size: 18),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      spec.title,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.5),
                                    ),
                                    Text(
                                      spec.subtitle,
                                      style: TextStyle(
                                          fontSize: 11.5,
                                          color: pColors.textMuted),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove section',
                                onPressed: () => _hideSection(id),
                                icon: Icon(
                                  Icons.remove_circle_outline_rounded,
                                  color: pColors.loss,
                                  size: 21,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  // Visually separated Hidden / Removed Sections area
                  if (_hiddenIds.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: pColors.softSurface.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: pColors.divider,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.visibility_off_outlined,
                                  size: 16, color: pColors.textMuted),
                              const SizedBox(width: 6),
                              Text(
                                'Hidden Sections (${_hiddenIds.length})',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: pColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          for (final id in _hiddenIds)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: CashewCard(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                child: Row(
                                  children: [
                                    Icon(_specById[id]!.icon,
                                        color: pColors.textMuted, size: 18),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _specById[id]!.title,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14),
                                          ),
                                          Text(
                                            _specById[id]!.subtitle,
                                            style: TextStyle(
                                                fontSize: 11.5,
                                                color: pColors.textMuted),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    FilledButton.tonalIcon(
                                      style: FilledButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 6),
                                      ),
                                      onPressed: () => _restoreSection(id),
                                      icon: const Icon(Icons.add_rounded,
                                          size: 16),
                                      label: const Text('Add'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(
                    context,
                    LayoutEditorResult(
                      order: [..._activeIds, ..._hiddenIds],
                      hidden: _hiddenIds.toSet(),
                    ),
                  );
                },
                child: const Text('Save Layout'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
