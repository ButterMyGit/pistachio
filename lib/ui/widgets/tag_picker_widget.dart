import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/sheets/category_editor_sheet.dart';

/// Displays ONLY the tags currently applied to an account/transaction/holding,
/// plus a clean "+ Add Tag" button that opens a picker & creator sheet.
/// Never displays unapplied tags inline so nothing looks falsely attached.
class AppliedTagsSection extends ConsumerWidget {
  const AppliedTagsSection({
    super.key,
    required this.selectedIds,
    required this.onChanged,
  });

  final Set<String> selectedIds;
  final void Function(Set<String> updated) onChanged;

  Future<void> _openTagPicker(BuildContext context, WidgetRef ref) async {
    final working = Set<String>.from(selectedIds);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Consumer(
        builder: (ctx, modalRef, _) {
          final allTags =
              modalRef.watch(categoriesStreamProvider).valueOrNull ?? [];
          final pColors = PistachioColors.of(ctx);
          return StatefulBuilder(
            builder: (ctx, setSheetState) => Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Select Tags',
                          style: TextStyle(
                              fontSize: 19, fontWeight: FontWeight.w700),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => showCategoryEditorSheet(ctx),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('New Tag'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (allTags.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Column(
                          children: [
                            Text(
                              'You haven\'t created any tags yet.',
                              style: TextStyle(color: pColors.textMuted),
                            ),
                            const SizedBox(height: 10),
                            FilledButton.icon(
                              onPressed: () => showCategoryEditorSheet(ctx),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Create Your First Tag'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 340),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: allTags.length,
                        itemBuilder: (_, idx) {
                          final tag = allTags[idx];
                          final checked = working.contains(tag.id);
                          return CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: checked,
                            secondary: CashewIcons.badge(
                              tag.iconName,
                              color: Color(tag.colorValue),
                              size: 36,
                            ),
                            title: Text(tag.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            onChanged: (v) {
                              setSheetState(() {
                                if (v == true) {
                                  working.add(tag.id);
                                } else {
                                  working.remove(tag.id);
                                }
                              });
                              onChanged(Set<String>.from(working));
                            },
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allTags = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final pColors = PistachioColors.of(context);
    final applied =
        allTags.where((t) => selectedIds.contains(t.id)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final tag in applied)
              InputChip(
                avatar: Image.asset(
                  CashewIcons.assetPath(tag.iconName),
                  width: 18,
                  height: 18,
                  errorBuilder: (_, __, ___) =>
                      Icon(Icons.label_rounded, size: 16, color: Color(tag.colorValue)),
                ),
                label: Text(
                  tag.name,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
                backgroundColor: Color(tag.colorValue).withValues(alpha: 0.18),
                onDeleted: () {
                  final next = Set<String>.from(selectedIds)..remove(tag.id);
                  onChanged(next);
                },
              ),
            ActionChip(
              avatar: const Icon(Icons.add_rounded, size: 16),
              label: Text(
                applied.isEmpty ? 'Add Tag' : 'Add',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
              onPressed: () => _openTagPicker(context, ref),
            ),
          ],
        ),
        if (applied.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'No tags applied (create custom tags anytime)',
              style: TextStyle(fontSize: 11.5, color: pColors.textMuted),
            ),
          ),
      ],
    );
  }
}

/// Clean 4-column modal icon picker sheet replacing the cramped horizontal strip.
Future<String?> showCashewIconPickerSheet(
  BuildContext context, {
  required String currentIcon,
  required Color accentColor,
}) {
  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Choose Icon',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 340),
            child: GridView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
              ),
              itemCount: CashewIcons.all.length,
              itemBuilder: (_, idx) {
                final icon = CashewIcons.all[idx];
                final sel = icon == currentIcon;
                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.pop(ctx, icon),
                  child: Container(
                    decoration: BoxDecoration(
                      color: sel
                          ? accentColor.withValues(alpha: 0.22)
                          : PistachioColors.of(ctx).cardSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: sel ? accentColor : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Image.asset(
                      CashewIcons.assetPath(icon),
                      width: 28,
                      height: 28,
                      errorBuilder: (_, __, ___) =>
                          Icon(Icons.account_balance_wallet, color: accentColor),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
