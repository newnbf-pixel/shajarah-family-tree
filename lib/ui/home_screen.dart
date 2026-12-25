import 'package:material_ui/material_ui.dart';

import '../models/family_models.dart';
import '../state/family_tree_controller.dart';
import 'pdf_preview_screen.dart';
import 'widgets/branch_manager_sheet.dart';
import 'widgets/kinship_sheet.dart';
import 'widgets/member_detail_sheet.dart';
import 'widgets/member_editor_sheet.dart';
import 'widgets/outline_tree_view.dart';
import 'widgets/search_sheet.dart';
import 'widgets/stats_and_backup_sheet.dart';
import 'widgets/tree_canvas_view.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final FamilyTreeController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  FamilyTreeController get ctrl => widget.controller;

  void _openMemberDetails(String memberId) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MemberDetailSheet(
        controller: ctrl,
        memberId: memberId,
        onAddChild: () {
          Navigator.pop(context);
          _openAddChildSheet(memberId);
        },
        onEditMember: () {
          Navigator.pop(context);
          _openEditMemberSheet(memberId);
        },
        onPromoteNewRoot: () {
          Navigator.pop(context);
          _openPromoteNewRootSheet();
        },
        onCompareKinship: () {
          Navigator.pop(context);
          _openKinshipSheet(initialFromId: memberId);
        },
        onJumpToMember: (id) {
          ctrl.selectMember(id, focusCanvas: true);
          _openMemberDetails(id);
        },
      ),
    );
  }

  void _openAddChildSheet(String parentId) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MemberEditorSheet(
        controller: ctrl,
        mode: MemberEditorMode.addChild,
        targetMemberId: parentId,
      ),
    );
  }

  void _openEditMemberSheet(String memberId) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MemberEditorSheet(
        controller: ctrl,
        mode: MemberEditorMode.editExisting,
        targetMemberId: memberId,
      ),
    );
  }

  void _openPromoteNewRootSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MemberEditorSheet(
        controller: ctrl,
        mode: MemberEditorMode.promoteNewRoot,
      ),
    );
  }

  void _openBranchManager() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BranchManagerSheet(controller: ctrl),
    );
  }

  void _openKinshipSheet({String? initialFromId}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => KinshipSheet(
        controller: ctrl,
        initialFromId: initialFromId,
      ),
    );
  }

  void _openStatsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatsAndBackupSheet(controller: ctrl),
    );
  }

  void _openSearchSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SearchSheet(
        controller: ctrl,
        onSelectMember: (id) {
          ctrl.selectMember(id, focusCanvas: true);
          _openMemberDetails(id);
        },
      ),
    );
  }

  void _openPdfPreview() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PdfPreviewScreen(controller: ctrl),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final stats = ctrl.intel.computeStatistics();
        final branches = ctrl.intel.branches;
        final selectedMember = ctrl.selectedMemberId != null
            ? ctrl.intel.memberById[ctrl.selectedMemberId!]
            : null;
        final fabTargetId = selectedMember?.id ?? ctrl.document.rootId;
        final fabTargetName = selectedMember?.name ??
            ctrl.intel.memberById[ctrl.document.rootId]?.name ??
            'الجذر';

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 14,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ctrl.document.familyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${stats.totalMembers} فرد • ${stats.totalGenerations} أجيال • ${stats.totalBranches} فروع',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'بحث في الشجرة',
                onPressed: _openSearchSheet,
                icon: const Icon(Icons.search_rounded),
              ),
              IconButton(
                tooltip: 'إظهار التقرير وطباعة PDF',
                onPressed: _openPdfPreview,
                icon: const Icon(Icons.picture_as_pdf_rounded),
              ),
              IconButton(
                tooltip: 'حاسبة صلة القرابة',
                onPressed: () => _openKinshipSheet(),
                icon: const Icon(Icons.hub_rounded),
              ),
              IconButton(
                tooltip: 'الإحصائيات وإدارة الشجرة',
                onPressed: _openStatsSheet,
                icon: const Icon(Icons.insights_rounded),
              ),
              IconButton(
                tooltip: isDark ? 'الوضع النهاري' : 'الوضع الليلي',
                onPressed: ctrl.toggleDarkMode,
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              // Smart Controls & Branch Distinction Bar
              Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF142126)
                      : const Color(0xFFFAF7EF),
                  border: Border(
                    bottom: BorderSide(
                      color: (isDark ? Colors.white : Colors.black)
                          .withValues(alpha: 0.08),
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    // Row 1: Color Distinction Mode + Layout Orientation
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                      child: Row(
                        children: [
                          // Branch Color Mode pills
                          for (final mode in BranchColorMode.values)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                avatar: Icon(
                                  mode.icon,
                                  size: 15,
                                  color: ctrl.colorMode == mode
                                      ? Colors.white
                                      : null,
                                ),
                                label: Text(
                                  mode.arabicLabel,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: ctrl.colorMode == mode
                                        ? Colors.white
                                        : null,
                                  ),
                                ),
                                selected: ctrl.colorMode == mode,
                                selectedColor: const Color(0xFF132A2E),
                                onSelected: (_) => ctrl.setColorMode(mode),
                              ),
                            ),
                          Container(
                            height: 22,
                            width: 1,
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            color: Colors.grey.withValues(alpha: 0.3),
                          ),
                          // View Mode pills
                          for (final vm in TreeViewMode.values)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                avatar: Icon(
                                  vm.icon,
                                  size: 15,
                                  color: ctrl.viewMode == vm
                                      ? Colors.white
                                      : null,
                                ),
                                label: Text(
                                  vm.arabicLabel,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: ctrl.viewMode == vm
                                        ? Colors.white
                                        : null,
                                  ),
                                ),
                                selected: ctrl.viewMode == vm,
                                selectedColor: const Color(0xFF0F766E),
                                onSelected: (_) => ctrl.setViewMode(vm),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Row 2: Smart Branch Filter Bar (فروع وأفخاذ العائلة)
                    SizedBox(
                      height: 44,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
                        children: [
                          _BranchPill(
                            label: 'الكل (${stats.totalMembers})',
                            color: const Color(0xFFC6933A),
                            selected: ctrl.focusedBranchAnchorId == null,
                            onTap: ctrl.clearBranchFocus,
                          ),
                          const SizedBox(width: 6),
                          for (final b in branches) ...[
                            _BranchPill(
                              label: '${b.title} (${b.memberCount})',
                              color: b.color,
                              selected:
                                  ctrl.focusedBranchAnchorId == b.anchorId,
                              isSubBranch: b.isSubBranch,
                              onTap: () => ctrl.focusBranch(b.anchorId),
                            ),
                            const SizedBox(width: 6),
                          ],
                          ActionChip(
                            visualDensity: VisualDensity.compact,
                            avatar: const Icon(
                              Icons.tune_rounded,
                              size: 15,
                            ),
                            label: const Text(
                              'إدارة الفروع',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: _openBranchManager,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Main Tree View (Canvas or Outline)
              Expanded(
                child: ctrl.viewMode == TreeViewMode.outlineList
                    ? OutlineTreeView(
                        controller: ctrl,
                        onOpenMemberDetails: _openMemberDetails,
                        onQuickAddChild: _openAddChildSheet,
                      )
                    : TreeCanvasView(
                        controller: ctrl,
                        onOpenMemberDetails: _openMemberDetails,
                        onQuickAddChild: _openAddChildSheet,
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openAddChildSheet(fabTargetId),
            backgroundColor: const Color(0xFF132A2E),
            foregroundColor: Colors.white,
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: Text(
              'إضافة ابن لـ $fabTargetName',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        );
      },
    );
  }
}

class _BranchPill extends StatelessWidget {
  const _BranchPill({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    this.isSubBranch = false,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final bool isSubBranch;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? color
              : (isDark ? const Color(0xFF1D2D33) : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color : color.withValues(alpha: 0.45),
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: selected ? Colors.white : color,
                shape: isSubBranch ? BoxShape.rectangle : BoxShape.circle,
                borderRadius: isSubBranch ? BorderRadius.circular(2) : null,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: selected
                    ? Colors.white
                    : (isDark ? Colors.white : const Color(0xFF162529)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
