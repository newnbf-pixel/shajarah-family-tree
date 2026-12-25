import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';
import '../../theme/app_theme.dart';

/// Dedicated manager for viewing, renaming, recoloring, and focusing family branches.
class BranchManagerSheet extends StatelessWidget {
  const BranchManagerSheet({
    super.key,
    required this.controller,
  });

  final FamilyTreeController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final branches = controller.intel.branches;

        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (context, scrollCtrl) {
            return Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF152226) : const Color(0xFFFAF8F3),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 36,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.account_tree_rounded,
                          color: Color(0xFFC6933A),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'مدير الفروع والأفخاذ الذكي',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'تمييز وتخصيص أسماء وألوان الفروع الرئيسية والفرعية',
                                style: TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        if (controller.focusedBranchAnchorId != null)
                          TextButton(
                            onPressed: controller.clearBranchFocus,
                            child: const Text('إلغاء العزل'),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: branches.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'أضف أبناء للجد المؤسس لتتشكّل الفروع الرئيسية وتُميّز تلقائياً بألوان ورموز نسبية ذكية.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollCtrl,
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                            itemCount: branches.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final b = branches[index];
                              final isFocused =
                                  controller.focusedBranchAnchorId ==
                                      b.anchorId;
                              return Container(
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF1D2D32)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isFocused
                                        ? b.color
                                        : b.color.withValues(alpha: 0.35),
                                    width: isFocused ? 2.2 : 1.1,
                                  ),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  leading: Container(
                                    width: 36,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: b.color,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      b.lineageCode,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          b.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: b.color.withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          b.isSubBranch
                                              ? 'فرع فرعي'
                                              : 'فرع رئيسي',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: b.color,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      'الأفراد: ${b.memberCount} • أحياء: ${b.livingCount} • عمق الأجيال: ${b.maxDepth}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'تعديل اسم ولون الفرع',
                                        onPressed: () =>
                                            _editBranchDialog(context, b),
                                        icon: const Icon(
                                          Icons.palette_outlined,
                                          size: 20,
                                        ),
                                      ),
                                      IconButton.filledTonal(
                                        tooltip: isFocused
                                            ? 'إلغاء التركيز'
                                            : 'التركيز على الفرع',
                                        onPressed: () {
                                          controller.focusBranch(b.anchorId);
                                          Navigator.pop(context);
                                        },
                                        icon: Icon(
                                          isFocused
                                              ? Icons.visibility_off_rounded
                                              : Icons
                                                  .center_focus_strong_rounded,
                                          size: 20,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _editBranchDialog(
    BuildContext context,
    BranchSummary branch,
  ) async {
    final member = controller.intel.memberById[branch.anchorId];
    if (member == null) return;
    final titleCtrl = TextEditingController(text: branch.title);
    var selectedColor = member.customColorValue ?? branch.color.toARGB32();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('تخصيص ${branch.title}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم الفرع / الفخذ',
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'لون الفرع:',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final c in BranchPalette.defaults)
                    GestureDetector(
                      onTap: () =>
                          setState(() => selectedColor = c.toARGB32()),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selectedColor == c.toARGB32()
                                ? Colors.black
                                : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                        child: selectedColor == c.toARGB32()
                            ? const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 18,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      controller.updateBranchCustomization(
        memberId: branch.anchorId,
        branchTitle: titleCtrl.text,
        customColorValue: selectedColor,
      );
    }
    titleCtrl.dispose();
  }
}
