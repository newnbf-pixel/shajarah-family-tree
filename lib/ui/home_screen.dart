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
import 'widgets/settings_tab.dart';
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
    // Start directly on Tree/Directory tab if user already has a saved family; otherwise Families Hub!
    _tabIndex = ctrl.hasFamilies ? 1 : 0;
  }

  void _notify(String message) {
    if (!mounted || !ctrl.settings.showActionToasts) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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
      _notify('تم ربط العوائل في شجرة موحدة بنجاح.');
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
      _notify('تم ربط العوائل بالأم الجامعة بنجاح.');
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
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('إظهار الرسم الشجري', style: AppTypography.body),
                subtitle: Text(
                  ctrl.settings.showVisualTree
                      ? 'مفعّل'
                      : 'ملغى — عرض الدليل الهرمي فقط',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkMuted(isDark),
                    fontWeight: FontWeight.w400,
                  ),
                ),
                value: ctrl.settings.showVisualTree,
                onChanged: (v) => ctrl.updateSettings(
                  ctrl.settings.copyWith(showVisualTree: v),
                ),
              ),
              if (ctrl.settings.showVisualTree) ...[
                const SizedBox(height: AppSpacing.sm),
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
                    selected: {ctrl.rawViewMode},
                    onSelectionChanged: (s) => ctrl.setViewMode(s.first),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Text(
                'نظام تمييز الفروع',
                style: AppTypography.caption.copyWith(
                  color: AppColors.inkMuted(isDark),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final cm in BranchColorMode.values)
                    ChoiceChip(
                      selected: ctrl.colorMode == cm,
                      label: Text(cm.arabicLabel),
                      onSelected: (_) => ctrl.setColorMode(cm),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() => _tabIndex = 3);
                  },
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  label: const Text('فتح جميع إعدادات الظهور والألوان والإشعارات'),
                ),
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
      _notify(err ?? 'تم استيراد العائلة بنجاح.');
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
        final primary = Theme.of(context).colorScheme.primary;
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
        final showTreeVisual = ctrl.settings.showVisualTree;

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
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                ),
                IconButton(
                  tooltip: 'خيارات العرض السريعة',
                  onPressed: _openDisplayOptionsSheet,
                  icon: const Icon(Icons.tune_rounded),
                ),
              ] else if (_tabIndex != 3) ...[
                IconButton(
                  tooltip: 'الإعدادات',
                  onPressed: () => setState(() => _tabIndex = 3),
                  icon: const Icon(Icons.settings_outlined),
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
                onQuickBackupAll: () async {
                  await Clipboard.setData(
                    ClipboardData(text: ctrl.exportAllFamiliesJsonPretty()),
                  );
                  ctrl.markBackupCompleted();
                  _notify('تم حفظ نسخة احتياطية لجميع العوائل في الحافظة.');
                },
              ),

              // Tab 1: Family Tree OR Structured Directory (when visual tree is disabled)
              _buildTreeTab(hasActive, branches, isDark, primary),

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
                onOpenMember: (memberId) {
                  ctrl.selectMember(memberId, focusCanvas: true);
                  setState(() => _tabIndex = 1);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _openMemberDetails(memberId);
                  });
                },
                onImportBackup: _openImportBackupDialog,
              ),

              // Tab 3: Full Settings (Display, Colors, Notifications, About)
              SettingsTab(
                controller: ctrl,
                onOpenBranchManager: _openBranchManager,
                onNotify: _notify,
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
                    backgroundColor: primary,
                    child: const Icon(Icons.family_restroom_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: ctrl.hasSmartLinkSuggestions,
                    backgroundColor: primary,
                    child: const Icon(Icons.family_restroom_rounded),
                  ),
                  label: 'العوائل',
                ),
                NavigationDestination(
                  icon: Icon(
                    showTreeVisual
                        ? Icons.account_tree_outlined
                        : Icons.format_list_bulleted_rounded,
                  ),
                  selectedIcon: Icon(
                    showTreeVisual
                        ? Icons.account_tree_rounded
                        : Icons.format_list_bulleted_rounded,
                  ),
                  label: showTreeVisual ? 'الشجرة' : 'الأفراد',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.picture_as_pdf_outlined),
                  selectedIcon: Icon(Icons.picture_as_pdf_rounded),
                  label: 'النتائج و PDF',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings_rounded),
                  label: 'الإعدادات',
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
    if (_tabIndex == 3) {
      return const Text('الإعدادات');
    }
    if (!ctrl.hasActiveFamily) {
      return Text(ctrl.settings.showVisualTree ? 'الشجرة' : 'الأفراد');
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
    Color primary,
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
                  'أنشئ عائلة جديدة لتبدأ ببناء سجلها وتوسيع فروعها.',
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

    final useOutlineOnly = !ctrl.settings.showVisualTree ||
        ctrl.viewMode == TreeViewMode.outlineList;

    return Column(
      children: [
        if (ctrl.settings.showBranchFilterBar && branches.length >= 2)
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
                  color: primary,
                  selected: ctrl.focusedBranchAnchorId == null,
                  onTap: ctrl.clearBranchFocus,
                ),
                const SizedBox(width: AppSpacing.sm),
                for (final b in branches) ...[
                  _CleanBranchChip(
                    label: '${b.title} (${b.memberCount})',
                    color: ctrl.colorMode == BranchColorMode.monochrome
                        ? primary
                        : b.color,
                    selected: ctrl.focusedBranchAnchorId == b.anchorId,
                    onTap: () => ctrl.focusBranch(b.anchorId),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
              ],
            ),
          ),
        Expanded(
          child: useOutlineOnly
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
