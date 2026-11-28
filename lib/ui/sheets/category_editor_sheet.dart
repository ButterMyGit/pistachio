import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:uuid/uuid.dart';

Future<void> showCategoryEditorSheet(
  BuildContext context, {
  Category? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _CategoryEditorSheet(existing: existing),
  );
}

class _CategoryEditorSheet extends ConsumerStatefulWidget {
  const _CategoryEditorSheet({this.existing});
  final Category? existing;

  @override
  ConsumerState<_CategoryEditorSheet> createState() =>
      _CategoryEditorSheetState();
}

class _CategoryEditorSheetState extends ConsumerState<_CategoryEditorSheet> {
  final _nameCtrl = TextEditingController();
  late String _iconName;
  late Color _color;

  @override
  void initState() {
    super.initState();
    _nameCtrl.text = widget.existing?.name ?? '';
    _iconName = widget.existing?.iconName ?? 'price-tag.png';
    _color = widget.existing != null
        ? Color(widget.existing!.colorValue)
        : PistachioPalettes.accentColors[3];
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final db = ref.read(databaseProvider);
    final id = widget.existing?.id ?? const Uuid().v4();
    await db.into(db.categories).insertOnConflictUpdate(
          CategoriesCompanion.insert(
            id: id,
            name: name,
            iconName: Value(_iconName),
            colorValue: Value(_color.toARGB32()),
          ),
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, inset + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CashewIcons.badge(_iconName, color: _color, size: 42),
              const SizedBox(width: 12),
              Text(
                widget.existing == null ? 'New Category / Tag' : 'Edit Category',
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              if (widget.existing != null)
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () async {
                    final db = ref.read(databaseProvider);
                    await (db.delete(db.categories)
                          ..where((t) => t.id.equals(widget.existing!.id)))
                        .go();
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Category Name',
              hintText: 'e.g. Tax-Free Growth, Cash Reserve, High Yield',
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: PistachioPalettes.accentColors.map((c) {
              final sel = c.toARGB32() == _color.toARGB32();
              return GestureDetector(
                onTap: () => setState(() => _color = c),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: sel
                        ? Border.all(
                            color: Theme.of(context).colorScheme.onSurface,
                            width: 3,
                          )
                        : null,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: CashewIcons.all.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final icon = CashewIcons.all[idx];
                final sel = icon == _iconName;
                return GestureDetector(
                  onTap: () => setState(() => _iconName = icon),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: sel ? _color : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: CashewIcons.badge(icon, color: _color, size: 40),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _save,
              child: const Text('Save Category'),
            ),
          ),
        ],
      ),
    );
  }
}
