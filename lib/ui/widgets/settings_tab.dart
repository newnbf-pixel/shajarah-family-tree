import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';
import '../../theme/app_theme.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({
    super.key,
    required this.controller,
    required this.onOpenBranchManager,
    required this.onNotify,
  });

  final FamilyTreeController controller;
  final VoidCallback onOpenBranchManager;
  final ValueChanged<String> onNotify;

  static const String appVersionLabel = '1.7.0';

  void _update(AppSettings next) {
    if (controller.settings.hapticFeedback) {
      HapticFeedback.selectionClick();
    }
    controller.updateSettings(next);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final s = controller.settings;

    return ListView(
      padding: AppSpacing.pageWithFab,
      children: [
        // ============================================================
        // 1. التحكم الكامل بالظهور (Display & Visibility)
        // ============================================================
        const _SectionLabel(title: 'التحكم بالظهور والعرض'),
        const SizedBox(height: AppSpacing.sm),
        _SettingsCard(
          children: [
            SwitchListTile(
              value: s.showVisualTree,
              onChanged: (v) => _update(s.copyWith(showVisualTree: v)),
              title: Text(
                'إظهار الرسم الشجري التفاعلي',
                style: AppTypography.body.copyWith(
                  color: AppColors.ink(isDark),
                ),
              ),
              subtitle: Text(
                s.showVisualTree
                    ? 'مفعّل — يمكنك إيقافه لإلغاء الرسم الشجري بالكامل والاعتماد على الدليل المنظم فقط'
                    : 'ملغى بالكامل — يتم عرض العائلة كدليل هرمي منظم بدون رسم شجري',
                style: AppTypography.caption.copyWith(
                  color: AppColors.inkMuted(isDark),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            if (s.showVisualTree) ...[
              const Divider(height: 1),
              Padding(
                padding: AppSpacing.card,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                            ),
                        ],
                        selected: {controller.rawViewMode},
                        onSelectionChanged: (sel) {
                          if (s.hapticFeedback) {
                            HapticFeedback.selectionClick();
                          }
                          controller.setViewMode(sel.first);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const Divider(height: 1),
            Padding(
              padding: AppSpacing.card,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'حجم البطاقات والنصوص',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.inkMuted(isDark),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<DisplayDensity>(
                      segments: [
                        for (final d in DisplayDensity.values)
                          ButtonSegment(
                            value: d,
                            label: Text(d.arabicLabel),
                          ),
                      ],
                      selected: {s.displayDensity},
                      onSelectionChanged: (sel) =>
                          _update(s.copyWith(displayDensity: sel.first)),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            _CleanSwitchRow(
              title: 'إظهار رموز النسب (1.2.1)',
              value: s.showLineageCodes,
              onChanged: (v) => _update(s.copyWith(showLineageCodes: v)),
            ),
            const Divider(height: 1),
            _CleanSwitchRow(
              title: 'إظهار اسم الأم والزوج/الزوجة على البطاقة',
              value: s.showMotherAndSpouseInfo,
              onChanged: (v) =>
                  _update(s.copyWith(showMotherAndSpouseInfo: v)),
            ),
            const Divider(height: 1),
            _CleanSwitchRow(
              title: 'إظهار سنوات الميلاد والوفاة',
              value: s.showLifespanYears,
              onChanged: (v) => _update(s.copyWith(showLifespanYears: v)),
            ),
            const Divider(height: 1),
            _CleanSwitchRow(
              title: 'إظهار شريط تصفية الفروع في الأعلى',
              value: s.showBranchFilterBar,
              onChanged: (v) => _update(s.copyWith(showBranchFilterBar: v)),
            ),
            if (s.showVisualTree) ...[
              const Divider(height: 1),
              _CleanSwitchRow(
                title: 'إظهار خطوط التزاوج الداخلي في الرسم',
                value: s.showMarriageArcs,
                onChanged: (v) => _update(s.copyWith(showMarriageArcs: v)),
              ),
            ],
            const Divider(height: 1),
            _CleanSwitchRow(
              title: 'تضمين الرسم الشجري في ملفات PDF',
              subtitle:
                  'عند الإيقاف يتم تصدير الإحصائيات وسجل الأنساب فقط بدون مخطط شجري',
              value: s.includePdfVisualTree,
              onChanged: (v) => _update(s.copyWith(includePdfVisualTree: v)),
            ),
            if (s.includePdfVisualTree) ...[
              const Divider(height: 1),
              Padding(
                padding: AppSpacing.card,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'شكل الرسم الافتراضي في PDF',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.inkMuted(isDark),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<PdfTreeStyle>(
                        segments: const [
                          ButtonSegment(
                            value: PdfTreeStyle.rectangular,
                            label: Text('مستطيلات (عادية)'),
                          ),
                          ButtonSegment(
                            value: PdfTreeStyle.botanicalLeaves,
                            label: Text('أوراق شجر (نباتية)'),
                          ),
                        ],
                        selected: {controller.pdfTreeStyle},
                        onSelectionChanged: (sel) {
                          if (s.hapticFeedback) {
                            HapticFeedback.selectionClick();
                          }
                          controller.setPdfTreeStyle(sel.first);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),

        const SizedBox(height: AppSpacing.xl),

        // ============================================================
        // 2. الألوان والمظهر (Colors & Theme)
        // ============================================================
        const _SectionLabel(title: 'الألوان والمظهر'),
        const SizedBox(height: AppSpacing.sm),
        _SettingsCard(
          children: [
            Padding(
              padding: AppSpacing.card,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'الوضع اللوني',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.inkMuted(isDark),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<AppThemePreference>(
                      segments: [
                        for (final pref in AppThemePreference.values)
                          ButtonSegment(
                            value: pref,
                            label: Text(pref.arabicLabel),
                          ),
                      ],
                      selected: {s.themePreference},
                      onSelectionChanged: (sel) =>
                          _update(s.copyWith(themePreference: sel.first)),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: AppSpacing.card,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'اللون الرئيسي للتطبيق',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.inkMuted(isDark),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: AppSpacing.sm,
                    crossAxisSpacing: AppSpacing.sm,
                    childAspectRatio: 2.35,
                    children: [
                      for (final preset in AppAccentPreset.values)
                        _AccentSwatchTile(
                          preset: preset,
                          selected: s.accentPreset == preset,
                          onTap: () => _update(s.copyWith(accentPreset: preset)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: AppSpacing.card,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'نظام تلوين الفروع والأفراد',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.inkMuted(isDark),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final mode in BranchColorMode.values)
                        ChoiceChip(
                          selected: s.colorMode == mode,
                          label: Text(mode.arabicLabel),
                          onSelected: (_) =>
                              _update(s.copyWith(colorMode: mode)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (controller.hasActiveFamily) ...[
              const Divider(height: 1),
              ListTile(
                leading: Icon(
                  Icons.palette_outlined,
                  size: 20,
                  color: primary,
                ),
                title: Text(
                  'تخصيص ألوان وأسماء الفروع',
                  style: AppTypography.body.copyWith(
                    color: AppColors.ink(isDark),
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_left_rounded,
                  size: 20,
                  color: AppColors.inkMuted(isDark),
                ),
                onTap: onOpenBranchManager,
              ),
            ],
          ],
        ),

        const SizedBox(height: AppSpacing.xl),

        // ============================================================
        // 3. الإشعارات والتنبيهات (Notifications & Alerts)
        // ============================================================
        const _SectionLabel(title: 'الإشعارات والتنبيهات'),
        const SizedBox(height: AppSpacing.sm),
        _SettingsCard(
          children: [
            _CleanSwitchRow(
              title: 'تنبيهات تشابه اسم الجذر بين العوائل',
              subtitle:
                  'إشعارك تلقائياً عند وجود عائلتين أو أكثر بنفس الجد المؤسس',
              value: s.notifyRootMatches,
              onChanged: (v) => _update(s.copyWith(notifyRootMatches: v)),
            ),
            const Divider(height: 1),
            _CleanSwitchRow(
              title: 'تنبيهات الأم المشتركة (إخوة لأم)',
              subtitle: 'اقتراح الربط عند تطابق اسم الأم بين عدة عوائل',
              value: s.notifyMotherMatches,
              onChanged: (v) => _update(s.copyWith(notifyMotherMatches: v)),
            ),
            const Divider(height: 1),
            _CleanSwitchRow(
              title: 'تنبيهات تطابق الأفراد عبر العوائل',
              subtitle: 'التنبيه عند تطابق جذر عائلة مع فرد داخل عائلة أخرى',
              value: s.notifyCrossMatches,
              onChanged: (v) => _update(s.copyWith(notifyCrossMatches: v)),
            ),
            const Divider(height: 1),
            _CleanSwitchRow(
              title: 'تذكير النسخ الاحتياطي',
              subtitle: 'عرض تذكير لحفظ نسخة احتياطية بعد تعديل البيانات',
              value: s.notifyBackupReminder,
              onChanged: (v) => _update(s.copyWith(notifyBackupReminder: v)),
            ),
            const Divider(height: 1),
            _CleanSwitchRow(
              title: 'إشعارات تأكيد العمليات',
              subtitle: 'إظهار رسائل تأكيد مختصرة بعد الإضافة أو الربط أو النسخ',
              value: s.showActionToasts,
              onChanged: (v) => _update(s.copyWith(showActionToasts: v)),
            ),
            const Divider(height: 1),
            _CleanSwitchRow(
              title: 'الاهتزاز اللمسي الخفيف',
              value: s.hapticFeedback,
              onChanged: (v) => _update(s.copyWith(hapticFeedback: v)),
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.xl),

        // ============================================================
        // 4. عن التطبيق والبيانات (About App)
        // ============================================================
        const _SectionLabel(title: 'عن التطبيق'),
        const SizedBox(height: AppSpacing.sm),
        _SettingsCard(
          children: [
            Padding(
              padding: AppSpacing.card,
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.12),
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Icon(
                      Icons.account_tree_outlined,
                      color: primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تطبيق شجرة النسب',
                          style: AppTypography.titleMd.copyWith(
                            color: AppColors.ink(isDark),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'الإصدار $appVersionLabel · يعمل بدون إنترنت',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.inkMuted(isDark),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: AppSpacing.card,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'الخصوصية وحفظ البيانات',
                    style: AppTypography.body.copyWith(
                      color: AppColors.ink(isDark),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'جميع بيانات العوائل والأنساب محفوظة محلياً بالكامل على جهازك فقط، ولا يتم رفعها أو مشاركتها مع أي جهة خارجية. يمكنك أخذ نسخة احتياطية بصيغة JSON في أي وقت.',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.inkMuted(isDark),
                      fontWeight: FontWeight.w400,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'أبرز الإمكانيات',
                    style: AppTypography.body.copyWith(
                      color: AppColors.ink(isDark),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  const _AboutBullet(
                    text: 'بناء وإدارة عدة عوائل وربطها بالجذر أو عبر أم مشتركة (إخوة لأم).',
                  ),
                  const _AboutBullet(
                    text: 'اختيار الأزواج وتحديد الأم للأبناء من جميع العوائل المحفوظة بربط ثنائي.',
                  ),
                  const _AboutBullet(
                    text: 'حاسبة صلة القرابة الدقيقة وتمييز الأشقاء والإخوة لأب ولأم.',
                  ),
                  const _AboutBullet(
                    text: 'تصدير وطباعة تقارير PDF بنمط المستطيلات أو أوراق الشجر النباتية.',
                  ),
                ],
              ),
            ),
            if (controller.hasFamilies) ...[
              const Divider(height: 1),
              ListTile(
                leading: Icon(
                  Icons.copy_all_outlined,
                  size: 20,
                  color: primary,
                ),
                title: Text(
                  'نسخ احتياطي لجميع العوائل (${controller.families.length})',
                  style: AppTypography.body.copyWith(
                    color: AppColors.ink(isDark),
                  ),
                ),
                onTap: () async {
                  await Clipboard.setData(
                    ClipboardData(
                      text: controller.exportAllFamiliesJsonPretty(),
                    ),
                  );
                  controller.markBackupCompleted();
                  onNotify('تم نسخ النسخة الاحتياطية لجميع العوائل إلى الحافظة.');
                },
              ),
            ],
            const Divider(height: 1),
            ListTile(
              leading: Icon(
                Icons.restart_alt_rounded,
                size: 20,
                color: AppColors.inkMuted(isDark),
              ),
              title: Text(
                'إعادة ضبط الإعدادات للافتراضي',
                style: AppTypography.body.copyWith(
                  color: AppColors.ink(isDark),
                ),
              ),
              onTap: () => _confirmReset(context),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة ضبط الإعدادات', style: AppTypography.titleMd),
        content: const Text(
          'سيتم إرجاع إعدادات الظهور والألوان والإشعارات إلى القيم الافتراضية دون المساس ببيانات العوائل المحفوظة.',
          style: AppTypography.bodyRegular,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('إعادة الضبط'),
          ),
        ],
      ),
    );
    if (ok == true) {
      controller.resetSettings();
      onNotify('تمت إعادة ضبط الإعدادات إلى الوضع الافتراضي.');
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Text(
      title,
      style: AppTypography.caption.copyWith(
        color: AppColors.inkMuted(isDark),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: AppColors.surface(isDark),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdAll,
        side: BorderSide(
          color: AppColors.border(isDark),
          width: AppSizes.strokeHairline,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _CleanSwitchRow extends StatelessWidget {
  const _CleanSwitchRow({
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      title: Text(
        title,
        style: AppTypography.body.copyWith(
          color: AppColors.ink(isDark),
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: AppTypography.caption.copyWith(
                color: AppColors.inkMuted(isDark),
                fontWeight: FontWeight.w400,
              ),
            )
          : null,
    );
  }
}

class _AccentSwatchTile extends StatelessWidget {
  const _AccentSwatchTile({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final AppAccentPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final swatch = isDark ? preset.darkPrimary : preset.lightPrimary;

    return Material(
      color: selected
          ? swatch.withValues(alpha: isDark ? 0.16 : 0.08)
          : AppColors.subtle(isDark),
      borderRadius: AppRadius.mdAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: AppRadius.mdAll,
            border: Border.all(
              color: selected ? swatch : AppColors.border(isDark),
              width: selected ? AppSizes.strokeActive : AppSizes.strokeHairline,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: swatch,
                  borderRadius: AppRadius.smAll,
                ),
                child: selected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 13,
                        color: Colors.white,
                      )
                    : null,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  preset.arabicLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.micro.copyWith(
                    color: AppColors.ink(isDark),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AboutBullet extends StatelessWidget {
  const _AboutBullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: AppTypography.caption.copyWith(
                color: AppColors.inkMuted(isDark),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
