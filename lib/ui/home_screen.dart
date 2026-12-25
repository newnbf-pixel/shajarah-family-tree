import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/family_linker_engine.dart';
import '../models/family_models.dart';
import '../state/family_tree_controller.dart';
import '../theme/app_theme.dart';
import 'pdf_preview_screen.dart';
import 'widgets/branch_manager_sheet.dart';
import 'widgets/create_family_sheet.dart';
import 'widgets/families_hub_tab.dart';
import 'widgets/kinship_sheet.dart';
import 'widgets/link_by_mother_sheet.dart';
import 'widgets/link_families_sheet.dart';
import 'widgets/member_detail_sheet.dart';
import 'widgets/member_editor_sheet.dart';
import 'widgets/outline_tree_view.dart';
import 'widgets/results_and_pdf_tab.dart';
import 'widgets/search_sheet.dart';
import 'widgets/tree_canvas_view.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final FamilyTreeController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tabIndex = 0;

  FamilyTreeController get ctrl => widget.controller;

  @override
  void initState() {
    super.initState();
    // Start directly on Tree tab if user already has a saved family; otherwise clean Families Hub!
    _tabIndex = ctrl.hasFamilies ? 1 : 0;
  }

  Future<void> _openCreateFamilySheet() async {
    final createdId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CreateFamilySheet(controller: ctrl),
    );
    if (createdId != null && mounted) {
      setState(() => _tabIndex = 1);
    }
  }

  Future<void> _openLinkFamiliesSheet({
    List<String> initialFamilyIds = const [],
    FamilyMergeStrategy? strategy,
    String? targetMemberId,
    String? initialSharedMotherName,
  }) async {
    final mergedId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LinkFamiliesSheet(
        controller: ctrl,
        initialSelectedFamilyIds: initialFamilyIds,
        initialStrategy: strategy,
        initialTargetMemberId: targetMemberId,
        initialSharedMotherName: initialSharedMotherName,
      ),
    );
    if (mergedId != null && mounted) {
      setState(() => _tabIndex = 1);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم ربط العوائل في شجرة موحدة بنجاح!'),
        ),
      );
    }
  }

  Future<void> _openLinkByMotherSheet({
    List<String> preselectedFamilyIds = const [],
    String? initialMotherName,
  }) async {
    final mergedId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LinkByMotherSheet(
        controller: ctrl,
        preselectedFamilyIds: preselectedFamilyIds,
        initialMotherName: initialMotherName,
      ),
    );
    if (mergedId != null && mounted) {
      setState(() => _tabIndex = 1);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم ربط العوائل بالأم الجامعة بنجاح!'),
        ),
      );
    }
  }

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
        onJumpToCrossFamilyMember: (familyId, memberId) {
          ctrl.navigateToMemberInFamily(familyId, memberId);
          setState(() => _tabIndex = 1);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _openMemberDetails(memberId);
          });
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

  void _openDisplayOptionsSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ListenableBuilder(
        listenable: ctrl,
        builder: (ctx, _) => Container(
          decoration: BoxDecoration(
            color: AppColors.surface(isDark),
            borderRadius: AppRadius.lgTop,
            border: Border(
              top: BorderSide(color: AppColors.border(isDark)),
            ),
          ),
          padding: AppSpacing.sheetBody,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: AppSizes.sheetHandleWidth,
                  height: AppSizes.sheetHandleHeight,
                  decoration: BoxDecoration(
                    color: AppColors.border(isDark),
                    borderRadius: AppRadius.smAll,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'خيارات العرض والتمييز',
                style: AppTypography.titleMd.copyWith(
                  color: AppColors.ink(isDark),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'طريقة عرض الشجرة',
                style: AppTypography.caption.copyWith(
                  color: AppColors.inkMuted(isDark),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<TreeViewMode>(
                  segments: [
                    for (final vm in TreeViewMode.values)
                      ButtonSegment(
                        value: vm,
                        label: Text(vm.arabicLabel),
                        icon: Icon(vm.icon, size: 16),
                      ),
                  ],
                  selected: {ctrl.viewMode},
                  onSelectionChanged: (s) => ctrl.setViewMode(s.first),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'نظام تمييز الفروع',
                style: AppTypography.caption.copyWith(
                  color: AppColors.inkMuted(isDark),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<BranchColorMode>(
                  segments: [
                    for (final cm in BranchColorMode.values)
                      ButtonSegment(
                        value: cm,
                        label: Text(cm.arabicLabel),
                        icon: Icon(cm.icon, size: 16),
                      ),
                  ],
                  selected: {ctrl.colorMode},
                  onSelectionChanged: (s) => ctrl.setColorMode(s.first),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.palette_outlined, size: 16),
                    label: const Text('تخصيص الفروع'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openBranchManager();
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.hub_outlined, size: 16),
                    label: const Text('حاسبة القرابة'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openKinshipSheet();
                    },
                  ),
                  FilterChip(
                    selected: ctrl.showMarriageArcs,
                    avatar: Icon(
                      Icons.link_rounded,
                      size: 16,
                      color: ctrl.showMarriageArcs ? AppColors.rose : null,
                    ),
                    label: const Text('خطوط التزاوج الداخلي'),
                    onSelected: (_) => ctrl.toggleMarriageArcs(),
                  ),
                  ActionChip(
                    avatar: Icon(
                      ctrl.isDarkMode
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      size: 16,
                    ),
                    label: Text(
                      ctrl.isDarkMode ? 'الوضع النهاري' : 'الوضع الليلي',
                    ),
                    onPressed: ctrl.toggleDarkMode,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openImportBackupDialog() async {
    final jsonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('استيراد عائلة (JSON)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: jsonCtrl,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'الصق نص النسخة الاحتياطية هنا...',
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () async {
                  final clip = await Clipboard.getData(Clipboard.kTextPlain);
                  if (clip?.text != null) jsonCtrl.text = clip!.text!;
                },
                icon: const Icon(Icons.paste_rounded, size: 18),
                label: const Text('لصق من الحافظة'),
              ),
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
            child: const Text('استيراد'),
          ),
        ],
      ),
    );

    if (ok == true && mounted) {
      final err = ctrl.importJson(jsonCtrl.text);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err ?? 'تم استيراد العائلة بنجاح!')),
      );
      if (err == null) {
        setState(() => _tabIndex = 1);
      }
    }
    jsonCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final hasActive = ctrl.hasActiveFamily;
        final stats = hasActive ? ctrl.intel.computeStatistics() : null;
        final branches = hasActive ? ctrl.intel.branches : const <BranchSummary>[];
        final selectedMember = (hasActive && ctrl.selectedMemberId != null)
            ? ctrl.intel.memberById[ctrl.selectedMemberId!]
            : null;
        final fabTargetId = selectedMember?.id ?? ctrl.document.rootId;
        final fabTargetName = selectedMember?.name ??
            ctrl.intel.memberById[ctrl.document.rootId]?.name ??
            'الجذر';

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 16,
            title: _buildTitle(stats),
            actions: [
              if (_tabIndex == 1 && hasActive) ...[
                IconButton(
                  tooltip: 'بحث',
                  onPressed: _openSearchSheet,
                  icon: const Icon(Icons.search_rounded),
                ),
                IconButton(
                  tooltip: 'طباعة PDF',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => PdfPreviewScreen(controller: ctrl),
                      ),
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                ),
                IconButton(
                  tooltip: 'خيارات العرض والفروع',
                  onPressed: _openDisplayOptionsSheet,
                  icon: const Icon(Icons.tune_rounded),
                ),
              ] else ...[
                IconButton(
                  tooltip: isDark ? 'الوضع النهاري' : 'الوضع الليلي',
                  onPressed: ctrl.toggleDarkMode,
                  icon: Icon(
                    isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  ),
                ),
              ],
            ],
          ),
          body: IndexedStack(
            index: _tabIndex,
            children: [
              // Tab 0: Families Hub
              FamiliesHubTab(
                controller: ctrl,
                onCreateFamily: _openCreateFamilySheet,
                onOpenFamilyTree: (id) {
                  ctrl.selectFamily(id);
                  setState(() => _tabIndex = 1);
                },
                onLinkFamilies: ({
                  initialFamilyIds = const [],
                  strategy,
                  targetMemberId,
                  initialSharedMotherName,
                }) =>
                    _openLinkFamiliesSheet(
                  initialFamilyIds: initialFamilyIds,
                  strategy: strategy,
                  targetMemberId: targetMemberId,
                  initialSharedMotherName: initialSharedMotherName,
                ),
                onLinkByMother: ({
                  preselectedFamilyIds = const [],
                  initialMotherName,
                }) =>
                    _openLinkByMotherSheet(
                  preselectedFamilyIds: preselectedFamilyIds,
                  initialMotherName: initialMotherName,
                ),
                onImportBackup: _openImportBackupDialog,
              ),

              // Tab 1: Clean Tree Workspace
              _buildTreeTab(hasActive, branches, isDark),

              // Tab 2: Results & PDF Print
              ResultsAndPdfTab(
                controller: ctrl,
                onCreateFamily: _openCreateFamilySheet,
                onOpenKinship: () => _openKinshipSheet(),
                onOpenBranchManager: _openBranchManager,
                onJumpToBranch: (anchorId) {
                  ctrl.focusBranch(anchorId);
                  setState(() => _tabIndex = 1);
                },
                onImportBackup: _openImportBackupDialog,
              ),
            ],
          ),
          floatingActionButton: (_tabIndex == 1 && hasActive)
              ? FloatingActionButton.extended(
                  onPressed: () => _openAddChildSheet(fabTargetId),
                  icon: const Icon(Icons.person_add_alt_1_outlined, size: 20),
                  label: Text(
                    'إضافة ابن لـ $fabTargetName',
                    style: AppTypography.body,
                  ),
                )
              : null,
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: AppColors.border(isDark),
                  width: AppSizes.strokeHairline,
                ),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
              destinations: [
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: ctrl.hasSmartLinkSuggestions,
                    backgroundColor: AppColors.brand(isDark),
                    child: const Icon(Icons.family_restroom_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: ctrl.hasSmartLinkSuggestions,
                    backgroundColor: AppColors.brand(isDark),
                    child: const Icon(Icons.family_restroom_rounded),
                  ),
                  label: 'العوائل',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.account_tree_outlined),
                  selectedIcon: Icon(Icons.account_tree_rounded),
                  label: 'الشجرة',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.picture_as_pdf_outlined),
                  selectedIcon: Icon(Icons.picture_as_pdf_rounded),
                  label: 'النتائج و PDF',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTitle(TreeStatistics? stats) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_tabIndex == 0) {
      return const Text('شجرة النسب');
    }
    if (_tabIndex == 2) {
      return const Text('النتائج وطباعة PDF');
    }
    if (!ctrl.hasActiveFamily) {
      return const Text('الشجرة');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          ctrl.document.familyName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (stats != null)
          Text(
            '${stats.totalMembers} فرد · ${stats.totalGenerations} أجيال',
            style: AppTypography.caption.copyWith(
              color: AppColors.inkMuted(isDark),
              fontWeight: FontWeight.w400,
            ),
          ),
      ],
    );
  }

  Widget _buildTreeTab(
    bool hasActive,
    List<BranchSummary> branches,
    bool isDark,
  ) {
    if (!hasActive) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.surface(isDark),
                      borderRadius: AppRadius.mdAll,
                      border: Border.all(color: AppColors.border(isDark)),
                    ),
                    child: Icon(
                      Icons.account_tree_outlined,
                      size: 28,
                      color: AppColors.inkMuted(isDark),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'لم تنشئ عائلة بعد',
                  textAlign: TextAlign.center,
                  style: AppTypography.titleMd.copyWith(
                    color: AppColors.ink(isDark),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'أنشئ عائلة جديدة لتبدأ برسم شجرتها وتوسيع فروعها.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyRegular.copyWith(
                    color: AppColors.inkMuted(isDark),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                FilledButton.icon(
                  onPressed: _openCreateFamilySheet,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('إنشاء عائلة جديدة'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        if (branches.length >= 2)
          Container(
            height: AppSizes.stripHeight,
            decoration: BoxDecoration(
              color: AppColors.surface(isDark),
              border: Border(
                bottom: BorderSide(
                  color: AppColors.border(isDark),
                  width: AppSizes.strokeHairline,
                ),
              ),
            ),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              children: [
                _CleanBranchChip(
                  label: 'الكل',
                  color: AppColors.brand(isDark),
                  selected: ctrl.focusedBranchAnchorId == null,
                  onTap: ctrl.clearBranchFocus,
                ),
                const SizedBox(width: AppSpacing.sm),
                for (final b in branches) ...[
                  _CleanBranchChip(
                    label: '${b.title} (${b.memberCount})',
                    color: b.color,
                    selected: ctrl.focusedBranchAnchorId == b.anchorId,
                    onTap: () => ctrl.focusBranch(b.anchorId),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
              ],
            ),
          ),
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
    );
  }
}

class _CleanBranchChip extends StatelessWidget {
  const _CleanBranchChip({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color : AppColors.subtle(isDark),
          borderRadius: AppRadius.smAll,
          border: Border.all(
            color: selected ? color : AppColors.border(isDark),
            width: AppSizes.strokeHairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: selected ? Colors.white : color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              label,
              style: AppTypography.caption.copyWith(
                color: selected ? Colors.white : AppColors.ink(isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
