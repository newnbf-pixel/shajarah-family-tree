import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/family_models.dart';
import 'branch_intelligence.dart';
import 'tree_layout_engine.dart';

class PdfReportOptions {
  const PdfReportOptions({
    this.includeVisualTree = true,
    this.includeDirectoryTable = true,
    this.focusedBranchAnchorId,
    this.colorMode = BranchColorMode.byBranch,
    this.treeStyle = PdfTreeStyle.rectangular,
  });

  final bool includeVisualTree;
  final bool includeDirectoryTable;
  final String? focusedBranchAnchorId;
  final BranchColorMode colorMode;
  final PdfTreeStyle treeStyle;
}

class PdfReportService {
  PdfReportService._();

  static pw.Font? _cachedRegular;
  static pw.Font? _cachedBold;

  static Future<(pw.Font, pw.Font)> _loadArabicFonts() async {
    if (_cachedRegular != null && _cachedBold != null) {
      return (_cachedRegular!, _cachedBold!);
    }
    final regData = await rootBundle.load('assets/fonts/Tajawal-Regular.ttf');
    final boldData = await rootBundle.load('assets/fonts/Tajawal-Bold.ttf');
    _cachedRegular = pw.Font.ttf(regData);
    _cachedBold = pw.Font.ttf(boldData);
    return (_cachedRegular!, _cachedBold!);
  }

  static PdfColor _toPdfColor(Color color) {
    return PdfColor.fromInt(color.toARGB32());
  }

  static PdfColor _tint(Color color, double factor) {
    final r = ((color.r * 255) + (255 - (color.r * 255)) * factor).round();
    final g = ((color.g * 255) + (255 - (color.g * 255)) * factor).round();
    final b = ((color.b * 255) + (255 - (color.b * 255)) * factor).round();
    return PdfColor(r / 255.0, g / 255.0, b / 255.0);
  }

  /// Generates a complete publication-grade Arabic PDF report of the family tree,
  /// including summary statistics, branches breakdown, a landscape vector tree chart,
  /// and a full hierarchical lineage directory table.
  static Future<Uint8List> buildFamilyTreeReportPdf({
    required BranchIntelligence intel,
    required PdfPageFormat pageFormat,
    PdfReportOptions options = const PdfReportOptions(),
  }) async {
    final (regularFont, boldFont) = await _loadArabicFonts();
    final pdf = pw.Document(
      title: intel.document.familyName,
      author: 'تطبيق شجرة النسب',
      creator: 'Shajarah Flutter App',
    );

    final theme = pw.ThemeData.withFont(
      base: regularFont,
      bold: boldFont,
    );

    final stats = intel.computeStatistics();
    final now = DateTime.now();
    final dateStr =
        '${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')}';

    // Determine members included (either full tree or focused branch + ancestors)
    final focusedId = options.focusedBranchAnchorId;
    final focusedSet = focusedId != null
        ? intel.getSubtreeMemberIds(focusedId)
        : <String>{};
    final focusedBranchTitle = focusedId != null
        ? intel.metaById[focusedId]?.activeBranchName
        : null;

    // Sort members hierarchically by lineage code
    final orderedMembers = _orderedDfsMembers(intel, focusedSet);

    const primaryDark = PdfColor.fromInt(0xFF1B4332);
    const goldAccent = PdfColor.fromInt(0xFF8C6A32);
    const softSand = PdfColor.fromInt(0xFFF6F5F0);
    const borderSand = PdfColor.fromInt(0xFFDBD9CF);

    // ---- PAGE 1: Executive Summary & Smart Branches Table ----
    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: pageFormat,
          margin: const pw.EdgeInsets.all(28),
          textDirection: pw.TextDirection.rtl,
          theme: theme,
        ),
        header: (ctx) => _buildPageHeader(
          familyName: intel.document.familyName,
          subtitle: focusedBranchTitle != null
              ? 'تقرير مخصص: $focusedBranchTitle'
              : 'تقرير شجرة العائلة والفروع',
          dateStr: dateStr,
          primaryDark: primaryDark,
          goldAccent: goldAccent,
        ),
        footer: (ctx) => _buildPageFooter(ctx, intel.document.familyName),
        build: (ctx) => [
          pw.SizedBox(height: 12),

          // Summary KPI Grid (restrained, architectural)
          pw.Row(
            children: [
              pw.Expanded(
                child: _kpiBox(
                  'إجمالي الأفراد',
                  '${stats.totalMembers}',
                  primaryDark,
                  softSand,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _kpiBox(
                  'عدد الأجيال',
                  '${stats.totalGenerations}',
                  primaryDark,
                  softSand,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _kpiBox(
                  'الفروع المميزة',
                  '${stats.totalBranches}',
                  primaryDark,
                  softSand,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _kpiBox(
                  'الأحياء / المتوفون',
                  '${stats.livingCount} / ${stats.deceasedCount}',
                  goldAccent,
                  softSand,
                ),
              ),
            ],
          ),

          pw.SizedBox(height: 14),

          // Gender & Largest Branch summary strip
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: pw.BoxDecoration(
              color: softSand,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: borderSand),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'الذكور: ${stats.maleCount}  •  الإناث: ${stats.femaleCount}',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 10.5,
                    color: primaryDark,
                  ),
                ),
                if (stats.largestBranchName != null)
                  pw.Text(
                    'أكبر فرع: ${stats.largestBranchName} (${stats.largestBranchCount} فرد)',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 10.5,
                      color: primaryDark,
                    ),
                  ),
              ],
            ),
          ),

          pw.SizedBox(height: 18),

          // Smart Branches Table
          pw.Text(
            'دليل الفروع والأفخاذ المميزة',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: primaryDark,
            ),
          ),
          pw.SizedBox(height: 8),

          if (intel.branches.isEmpty)
            pw.Text(
              'لا توجد فروع مضافة بعد تحت الجد المؤسس.',
              style: const pw.TextStyle(fontSize: 11),
            )
          else
            pw.Table(
              border: pw.TableBorder.all(color: borderSand, width: 0.6),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.2),
                1: const pw.FlexColumnWidth(1.0),
                2: const pw.FlexColumnWidth(1.1),
                3: const pw.FlexColumnWidth(1.3),
                4: const pw.FlexColumnWidth(2.4),
                5: const pw.FlexColumnWidth(1.0),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: primaryDark),
                  children: [
                    _th('عمق الأجيال'),
                    _th('الأحياء'),
                    _th('الأفراد'),
                    _th('التصنيف'),
                    _th('اسم الفرع / الفخذ'),
                    _th('الرمز'),
                  ],
                ),
                for (final b in intel.branches)
                  pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: _tint(b.color, 0.92),
                    ),
                    children: [
                      _td('${b.maxDepth}'),
                      _td('${b.livingCount}'),
                      _td('${b.memberCount}', bold: true),
                      _td(b.isSubBranch ? 'فرع فرعي' : 'فرع رئيسي'),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 5,
                        ),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.end,
                          children: [
                            pw.Expanded(
                              child: pw.Text(
                                b.title,
                                textAlign: pw.TextAlign.right,
                                style: pw.TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                            ),
                            pw.SizedBox(width: 5),
                            pw.Container(
                              width: 8,
                              height: 8,
                              decoration: pw.BoxDecoration(
                                color: _toPdfColor(b.color),
                                shape: pw.BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _td(b.lineageCode, bold: true, color: _toPdfColor(b.color)),
                    ],
                  ),
              ],
            ),

          pw.SizedBox(height: 18),

          // Distribution across generations
          pw.Text(
            'توزيع أفراد العائلة عبر الأجيال',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: primaryDark,
            ),
          ),
          pw.SizedBox(height: 8),
          for (final entry in stats.membersByGeneration.entries)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 5),
              child: pw.Row(
                children: [
                  pw.SizedBox(
                    width: 34,
                    child: pw.Text(
                      '${entry.value}',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Stack(
                      children: [
                        pw.Container(
                          height: 10,
                          decoration: pw.BoxDecoration(
                            color: softSand,
                            borderRadius: pw.BorderRadius.circular(3),
                          ),
                        ),
                        pw.Container(
                          height: 10,
                          width: stats.totalMembers == 0
                              ? 0
                              : (entry.value / stats.totalMembers) * 380,
                          decoration: pw.BoxDecoration(
                            color: primaryDark,
                            borderRadius: pw.BorderRadius.circular(3),
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.SizedBox(
                    width: 90,
                    child: pw.Text(
                      'الجيل ${entry.key}',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );

    // ---- PAGE 2: Landscape Vector Visual Family Tree Diagram ----
    if (options.includeVisualTree) {
      final layout = TreeLayoutEngine.compute(
        intel: intel,
        collapsedNodeIds: const {},
        colorMode: options.colorMode,
        isDark: false,
        isHorizontal: false,
      );

      final landscapeFormat = pageFormat.landscape;
      pdf.addPage(
        pw.Page(
          pageTheme: pw.PageTheme(
            pageFormat: landscapeFormat,
            margin: const pw.EdgeInsets.all(20),
            textDirection: pw.TextDirection.rtl,
            theme: theme,
          ),
          build: (ctx) {
            if (options.treeStyle == PdfTreeStyle.botanicalLeaves) {
              return _buildBotanicalLeafTreePage(
                intel: intel,
                layout: layout,
                landscapeFormat: landscapeFormat,
                focusedSet: focusedSet,
                options: options,
                dateStr: dateStr,
                primaryDark: primaryDark,
                goldAccent: goldAccent,
                borderSand: borderSand,
              );
            }
            return _buildRectangularTreePage(
              intel: intel,
              layout: layout,
              landscapeFormat: landscapeFormat,
              focusedSet: focusedSet,
              options: options,
              dateStr: dateStr,
              primaryDark: primaryDark,
              borderSand: borderSand,
            );
          },
        ),
      );
    }

    // ---- PAGE 3+: Complete Hierarchical Lineage Directory ----
    if (options.includeDirectoryTable) {
      pdf.addPage(
        pw.MultiPage(
          pageTheme: pw.PageTheme(
            pageFormat: pageFormat,
            margin: const pw.EdgeInsets.all(24),
            textDirection: pw.TextDirection.rtl,
            theme: theme,
          ),
          header: (ctx) => _buildPageHeader(
            familyName: intel.document.familyName,
            subtitle: 'سجل الأنساب الكامل (${orderedMembers.length} فرد)',
            dateStr: dateStr,
            primaryDark: primaryDark,
            goldAccent: goldAccent,
          ),
          footer: (ctx) => _buildPageFooter(ctx, intel.document.familyName),
          build: (ctx) => [
            pw.SizedBox(height: 10),
            pw.Table(
              border: pw.TableBorder.all(color: borderSand, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.5),
                1: const pw.FlexColumnWidth(1.3),
                2: const pw.FlexColumnWidth(2.6),
                3: const pw.FlexColumnWidth(1.4),
                4: const pw.FlexColumnWidth(1.7),
                5: const pw.FlexColumnWidth(0.9),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: primaryDark),
                  children: [
                    _th('الأم / الزوج / المدينة'),
                    _th('الحالة / الميلاد'),
                    _th('سلسلة النسب'),
                    _th('الفرع'),
                    _th('الاسم'),
                    _th('الرمز'),
                  ],
                ),
                for (var i = 0; i < orderedMembers.length; i++)
                  _buildDirectoryRow(intel, orderedMembers[i], i.isEven),
              ],
            ),
          ],
        ),
      );
    }

    return pdf.save();
  }

  /// Generates a formal Arabic Kinship Calculation Result Certificate PDF.
  static Future<Uint8List> buildKinshipCertificatePdf({
    required BranchIntelligence intel,
    required KinshipResult kinship,
    required PdfPageFormat pageFormat,
  }) async {
    final (regularFont, boldFont) = await _loadArabicFonts();
    final pdf = pw.Document(
      title: 'نتيجة صلة القرابة — ${intel.document.familyName}',
      author: 'تطبيق شجرة النسب',
    );
    final theme = pw.ThemeData.withFont(base: regularFont, bold: boldFont);

    const primaryDark = PdfColor.fromInt(0xFF132A2E);
    const goldAccent = PdfColor.fromInt(0xFFC6933A);
    const softSand = PdfColor.fromInt(0xFFF7F4EC);
    const borderSand = PdfColor.fromInt(0xFFDCD3BF);

    final fromMember = intel.memberById[kinship.fromId];
    final toMember = intel.memberById[kinship.toId];
    final lcaMember = intel.memberById[kinship.lowestCommonAncestorId];
    final fromMeta = intel.metaById[kinship.fromId];
    final toMeta = intel.metaById[kinship.toId];
    final now = DateTime.now();
    final dateStr =
        '${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')}';

    pdf.addPage(
      pw.Page(
        pageTheme: pw.PageTheme(
          pageFormat: pageFormat,
          margin: const pw.EdgeInsets.all(32),
          textDirection: pw.TextDirection.rtl,
          theme: theme,
        ),
        build: (ctx) => pw.Container(
          padding: const pw.EdgeInsets.all(20),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: goldAccent, width: 2),
            borderRadius: pw.BorderRadius.circular(14),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _buildPageHeader(
                familyName: intel.document.familyName,
                subtitle: 'وثيقة نتيجة صلة القرابة والنسب',
                dateStr: dateStr,
                primaryDark: primaryDark,
                goldAccent: goldAccent,
              ),
              pw.SizedBox(height: 22),

              // Highlighted Relationship Result Box
              pw.Container(
                padding: const pw.EdgeInsets.all(18),
                decoration: pw.BoxDecoration(
                  color: softSand,
                  borderRadius: pw.BorderRadius.circular(12),
                  border: pw.Border.all(color: goldAccent, width: 1.4),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(
                      'نتيجة صلة القرابة',
                      style: const pw.TextStyle(
                        fontSize: 12,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      kinship.relationshipTitle,
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                        color: primaryDark,
                      ),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      kinship.detailedExplanation,
                      textAlign: pw.TextAlign.center,
                      style: const pw.TextStyle(fontSize: 11.5, lineSpacing: 4),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 20),

              // Both members cards
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: _kinshipPersonBox(
                      label: 'الفرد الثاني',
                      name: toMember?.displayNameWithTitle ?? '',
                      lineage: toMeta?.fullPaternalLineage ?? '',
                      branch: toMeta?.activeBranchName ?? '',
                      code: toMeta?.lineageCode ?? '',
                      borderColor: borderSand,
                    ),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Expanded(
                    child: _kinshipPersonBox(
                      label: 'الفرد الأول (المرجع)',
                      name: fromMember?.displayNameWithTitle ?? '',
                      lineage: fromMeta?.fullPaternalLineage ?? '',
                      branch: fromMeta?.activeBranchName ?? '',
                      code: fromMeta?.lineageCode ?? '',
                      borderColor: borderSand,
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 20),

              // Common Ancestor & Path Chain
              pw.Text(
                'الجد المشترك ومسار الاتصال النسبي:',
                style: pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                  color: primaryDark,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: softSand,
                  borderRadius: pw.BorderRadius.circular(10),
                  border: pw.Border.all(color: borderSand),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'الجد المشترك الأقرب: ${lcaMember?.displayNameWithTitle ?? ''}',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 11.5,
                        color: primaryDark,
                      ),
                    ),
                    pw.SizedBox(height: 10),
                    pw.Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final id in kinship.pathMemberIds)
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: pw.BoxDecoration(
                              color: id == kinship.lowestCommonAncestorId
                                  ? goldAccent
                                  : PdfColors.white,
                              borderRadius: pw.BorderRadius.circular(6),
                              border: pw.Border.all(color: borderSand),
                            ),
                            child: pw.Text(
                              intel.memberById[id]?.name ?? '',
                              style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: id == kinship.lowestCommonAncestorId
                                    ? PdfColors.white
                                    : primaryDark,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.Spacer(),
              pw.Divider(color: borderSand),
              pw.Text(
                'صادر من تطبيق شجرة النسب — $dateStr',
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey600,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return pdf.save();
  }

  static List<FamilyMember> _orderedDfsMembers(
    BranchIntelligence intel,
    Set<String> focusedSet,
  ) {
    final result = <FamilyMember>[];
    final visited = <String>{};
    void walk(String id) {
      if (!visited.add(id)) return;
      final m = intel.memberById[id];
      if (m == null) return;
      if (focusedSet.isEmpty || focusedSet.contains(id)) {
        result.add(m);
      }
      for (final kid in intel.childrenByParentId[id] ?? const <FamilyMember>[]) {
        walk(kid.id);
      }
    }

    walk(intel.document.rootId);
    return result;
  }

  /// Classic structured rectangular chart page (top-down pedigree).
  static pw.Widget _buildRectangularTreePage({
    required BranchIntelligence intel,
    required TreeLayoutResult layout,
    required PdfPageFormat landscapeFormat,
    required Set<String> focusedSet,
    required PdfReportOptions options,
    required String dateStr,
    required PdfColor primaryDark,
    required PdfColor borderSand,
  }) {
    final availW = landscapeFormat.width - 40;
    final availH = landscapeFormat.height - 92;

    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;
    for (final n in layout.nodes.values) {
      minX = math.min(minX, n.rect.left);
      minY = math.min(minY, n.rect.top);
      maxX = math.max(maxX, n.rect.right);
      maxY = math.max(maxY, n.rect.bottom);
    }
    if (!minX.isFinite) {
      minX = 0;
      minY = 0;
      maxX = 600;
      maxY = 400;
    }

    final contentW = math.max(1.0, (maxX - minX) + 40);
    final contentH = math.max(1.0, (maxY - minY) + 40);
    final scale = math.min(availW / contentW, availH / contentH).clamp(0.15, 1.0);
    final offsetX = (availW - contentW * scale) / 2 - (minX - 20) * scale;
    final offsetY = (availH - contentH * scale) / 2 - (minY - 20) * scale;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: pw.BoxDecoration(
            color: primaryDark,
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'تاريخ الطباعة: $dateStr',
                style: const pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 9,
                ),
              ),
              pw.Text(
                'المخطط الشجري (مستطيلات) — ${intel.document.familyName}',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Expanded(
          child: pw.Container(
            decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xFFFAF9F5),
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: borderSand),
            ),
            child: pw.Stack(
              children: [
                // Crisp orthogonal-rounded vector connectors
                pw.Positioned.fill(
                  child: pw.CustomPaint(
                    painter: (canvas, size) {
                      for (final edge in layout.edges) {
                        final isDimmed = focusedSet.isNotEmpty &&
                            !(focusedSet.contains(edge.fromId) &&
                                focusedSet.contains(edge.toId));

                        final sx = edge.start.dx * scale + offsetX;
                        final sy = size.y - (edge.start.dy * scale + offsetY);
                        final ex = edge.end.dx * scale + offsetX;
                        final ey = size.y - (edge.end.dy * scale + offsetY);
                        final midY = (sy + ey) / 2;

                        canvas
                          ..setStrokeColor(
                            isDimmed
                                ? const PdfColor.fromInt(0xFFD5D5D5)
                                : _toPdfColor(edge.color),
                          )
                          ..setLineWidth(math.max(0.8, 1.8 * scale))
                          ..moveTo(sx, sy)
                          ..curveTo(sx, midY, ex, midY, ex, ey)
                          ..strokePath();
                      }

                      // Intra-family marriage connector arcs in heritage rose dashed lines
                      for (final mar in intel.intraFamilyMarriages) {
                        final nA = layout.nodes[mar.memberAId];
                        final nB = layout.nodes[mar.memberBId];
                        if (nA == null || nB == null) continue;
                        final aOnLeft = nA.center.dx <= nB.center.dx;
                        final sx = (aOnLeft ? nA.rect.right : nA.rect.left) *
                                scale +
                            offsetX;
                        final sy = size.y - (nA.center.dy * scale + offsetY);
                        final ex = (aOnLeft ? nB.rect.left : nB.rect.right) *
                                scale +
                            offsetX;
                        final ey = size.y - (nB.center.dy * scale + offsetY);
                        final midX = (sx + ex) / 2;
                        final lift = math.max(12.0, 28.0 * scale);
                        final cy = math.max(sy, ey) + lift;
                        canvas
                          ..saveContext()
                          ..setLineDashPattern([4, 3])
                          ..setStrokeColor(
                            const PdfColor.fromInt(0xFF9F3A56),
                          )
                          ..setLineWidth(math.max(0.8, 1.4 * scale))
                          ..moveTo(sx, sy)
                          ..curveTo(midX, cy, midX, cy, ex, ey)
                          ..strokePath()
                          ..restoreContext();
                      }
                    },
                  ),
                ),

                for (final entry in layout.nodes.entries)
                  _buildPdfTreeNode(
                    intel: intel,
                    pos: entry.value,
                    scale: scale,
                    offsetX: offsetX,
                    offsetY: offsetY,
                    colorMode: options.colorMode,
                    isDimmed: focusedSet.isNotEmpty &&
                        !focusedSet.contains(entry.key),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Natural botanical palette harmonized with branch index for leaf tree mode.
  static const List<PdfColor> _botanicalLeafPalette = [
    PdfColor.fromInt(0xFF2D6A4F), // Deep Laurel Green
    PdfColor.fromInt(0xFF3E7C59), // Botanical Emerald
    PdfColor.fromInt(0xFF4A6B3E), // Olive Grove
    PdfColor.fromInt(0xFF2B6777), // Cypress Teal
    PdfColor.fromInt(0xFF6B7B32), // Sage Moss
    PdfColor.fromInt(0xFF3A5A40), // Pine Needle
    PdfColor.fromInt(0xFF7B6232), // Warm Autumn Ochre
    PdfColor.fromInt(0xFF52796F), // Eucalyptus
  ];

  static PdfColor _resolveBotanicalLeafColor(
    BranchIntelligence intel,
    String memberId,
    BranchColorMode colorMode,
  ) {
    if (colorMode == BranchColorMode.byGender) {
      final m = intel.memberById[memberId];
      return m?.gender == Gender.female
          ? const PdfColor.fromInt(0xFF8E4158) // Botanical Rose Leaf
          : const PdfColor.fromInt(0xFF2D6A4F); // Laurel Green
    }
    final meta = intel.metaById[memberId];
    if (meta == null) return _botanicalLeafPalette.first;
    if (colorMode == BranchColorMode.byGeneration) {
      return _botanicalLeafPalette[
          (meta.generation - 1).clamp(0, 99) % _botanicalLeafPalette.length];
    }
    // By branch: map each branch anchor deterministically to a natural botanical green/olive tone
    final idx = intel.branches.indexWhere((b) => b.anchorId == meta.activeBranchId);
    if (idx >= 0) {
      return _botanicalLeafPalette[idx % _botanicalLeafPalette.length];
    }
    return _botanicalLeafPalette.first;
  }

  static PdfColor _blendPdf(PdfColor a, PdfColor b, double t) {
    return PdfColor(
      a.red + (b.red - a.red) * t,
      a.green + (b.green - a.green) * t,
      a.blue + (b.blue - a.blue) * t,
    );
  }

  /// Organic botanical family tree page: sculpted wooden trunk & roots at bottom,
  /// curving tapered branches rising upward, decorative foliage sprouts, and each
  /// family member rendered inside a vector botanical leaf!
  static pw.Widget _buildBotanicalLeafTreePage({
    required BranchIntelligence intel,
    required TreeLayoutResult layout,
    required PdfPageFormat landscapeFormat,
    required Set<String> focusedSet,
    required PdfReportOptions options,
    required String dateStr,
    required PdfColor primaryDark,
    required PdfColor goldAccent,
    required PdfColor borderSand,
  }) {
    final availW = landscapeFormat.width - 40;
    final availH = landscapeFormat.height - 92;

    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;
    for (final n in layout.nodes.values) {
      minX = math.min(minX, n.rect.left);
      minY = math.min(minY, n.rect.top);
      maxX = math.max(maxX, n.rect.right);
      maxY = math.max(maxY, n.rect.bottom);
    }
    if (!minX.isFinite) {
      minX = 0;
      minY = 0;
      maxX = 600;
      maxY = 400;
    }

    // Reserve sculpted trunk & meadow base at the bottom of the botanical canvas
    final trunkZoneH = (availH * 0.17).clamp(52.0, 82.0);
    const sidePad = 28.0;
    const topPad = 24.0;
    final treeAreaW = math.max(100.0, availW - sidePad * 2);
    final treeAreaH = math.max(100.0, availH - topPad - trunkZoneH);

    final contentW = math.max(1.0, (maxX - minX) + 32);
    final contentH = math.max(1.0, (maxY - minY) + 24);
    final scale =
        math.min(treeAreaW / contentW, treeAreaH / contentH).clamp(0.15, 0.96);

    final scaledW = contentW * scale;
    final scaledH = contentH * scale;
    final offsetX = sidePad + (treeAreaW - scaledW) / 2;
    // Anchor bottom of inverted tree right above the trunk zone!
    final offsetY = topPad + (treeAreaH - scaledH);

    // Helper: convert layout (lx, ly) into top-down Stack coordinates (sx, sy) with inverted Y
    // so Generation 1 (root) sits at the bottom atop the trunk and descendants grow UPWARD!
    double toStackX(double lx) => offsetX + (lx - minX + 16) * scale;
    double toStackY(double ly) => offsetY + (maxY - ly + 12) * scale;

    final rootPos = layout.nodes[intel.document.rootId] ??
        (layout.nodes.isNotEmpty ? layout.nodes.values.first : null);

    const barkDark = PdfColor.fromInt(0xFF4A2E1B);
    const barkMid = PdfColor.fromInt(0xFF6B4426);
    const barkHighlight = PdfColor.fromInt(0xFF8C5D38);
    const twigGreenBrown = PdfColor.fromInt(0xFF4F623B);
    const canopyHalo = PdfColor.fromInt(0xFFEDF3EC);
    const meadowFill = PdfColor.fromInt(0xFFE3ECE1);
    const meadowStroke = PdfColor.fromInt(0xFF9BB498);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: pw.BoxDecoration(
            color: primaryDark,
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'تاريخ الطباعة: $dateStr',
                style: const pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 9,
                ),
              ),
              pw.Text(
                'شجرة العائلة النباتية — ${intel.document.familyName}',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Expanded(
          child: pw.Container(
            decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xFFFCFBF6),
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: borderSand, width: 1.2),
            ),
            child: pw.Stack(
              children: [
                // Full vector botanical illustration layer: canopy, meadow, trunk, branches, leaves!
                pw.Positioned.fill(
                  child: pw.CustomPaint(
                    painter: (canvas, size) {
                      // 1) Subtle inner botanical frame hairline
                      canvas
                        ..setStrokeColor(const PdfColor.fromInt(0xFFE5E2D6))
                        ..setLineWidth(0.7)
                        ..drawRRect(6, 6, size.x - 12, size.y - 12, 5, 5)
                        ..strokePath();

                      // 2) Soft watercolor-like botanical canopy cloud behind descendants (Gen 2+)
                      for (final pos in layout.nodes.values) {
                        if (pos.generation <= 1) continue;
                        final cx = toStackX(pos.center.dx);
                        final cy = size.y - toStackY(pos.center.dy);
                        final haloRx = math.max(26.0, pos.rect.width * scale * 0.72);
                        final haloRy = math.max(18.0, pos.rect.height * scale * 0.72);
                        canvas
                          ..setFillColor(canopyHalo)
                          ..drawEllipse(cx, cy, haloRx, haloRy)
                          ..fillPath();
                      }

                      // 3) Gentle ground meadow hill at the base
                      final groundH = math.max(18.0, trunkZoneH * 0.34);
                      canvas
                        ..setFillColor(meadowFill)
                        ..moveTo(8, 8)
                        ..lineTo(size.x - 8, 8)
                        ..lineTo(size.x - 8, groundH * 0.65)
                        ..curveTo(
                          size.x * 0.72,
                          groundH * 1.45,
                          size.x * 0.28,
                          groundH * 1.45,
                          8,
                          groundH * 0.65,
                        )
                        ..closePath()
                        ..fillPath();

                      canvas
                        ..setStrokeColor(meadowStroke)
                        ..setLineWidth(0.9)
                        ..moveTo(14, groundH * 0.7)
                        ..curveTo(
                          size.x * 0.32,
                          groundH * 1.42,
                          size.x * 0.68,
                          groundH * 1.42,
                          size.x - 14,
                          groundH * 0.7,
                        )
                        ..strokePath();

                      // 4) Sculpted wooden tree trunk + flaring roots anchored to the Root Ancestor
                      if (rootPos != null) {
                        final rootCx = toStackX(rootPos.center.dx);
                        final rootBottomY =
                            size.y - toStackY(rootPos.rect.top);
                        final trunkTopY =
                            math.max(groundH + 14, rootBottomY + 4);
                        final halfTopW = math.max(11.0, 20.0 * scale);
                        final halfBaseW = math.max(26.0, 44.0 * scale);
                        final baseY = groundH * 0.62;

                        // Main sculpted trunk body
                        canvas
                          ..setFillColor(barkMid)
                          ..setStrokeColor(barkDark)
                          ..setLineWidth(1.2)
                          ..moveTo(rootCx - halfBaseW, baseY)
                          ..curveTo(
                            rootCx - halfTopW * 1.35,
                            baseY + (trunkTopY - baseY) * 0.28,
                            rootCx - halfTopW * 1.15,
                            baseY + (trunkTopY - baseY) * 0.72,
                            rootCx - halfTopW,
                            trunkTopY,
                          )
                          ..lineTo(rootCx + halfTopW, trunkTopY)
                          ..curveTo(
                            rootCx + halfTopW * 1.15,
                            baseY + (trunkTopY - baseY) * 0.72,
                            rootCx + halfTopW * 1.35,
                            baseY + (trunkTopY - baseY) * 0.28,
                            rootCx + halfBaseW,
                            baseY,
                          )
                          ..curveTo(
                            rootCx + halfBaseW * 0.45,
                            baseY - 4,
                            rootCx - halfBaseW * 0.45,
                            baseY - 4,
                            rootCx - halfBaseW,
                            baseY,
                          )
                          ..closePath()
                          ..fillAndStrokePath();

                        // Bark highlight grain lines along the trunk
                        canvas
                          ..setStrokeColor(barkHighlight)
                          ..setLineWidth(0.85);
                        for (final frac in [-0.45, 0.0, 0.45]) {
                          final bx = rootCx + halfBaseW * 0.48 * frac;
                          final tx = rootCx + halfTopW * 0.62 * frac;
                          canvas
                            ..moveTo(bx, baseY + 4)
                            ..curveTo(
                              (bx + tx) / 2 - frac * 3,
                              (baseY + trunkTopY) / 2,
                              tx,
                              trunkTopY - 6,
                              tx,
                              trunkTopY - 3,
                            )
                            ..strokePath();
                        }

                        // Decorative twin ground sprouts beside trunk base
                        _drawAccentSproutLeaf(
                          canvas,
                          rootCx - halfBaseW * 0.92,
                          baseY + 5,
                          math.max(7, 11 * scale),
                          math.pi * 0.78,
                          const PdfColor.fromInt(0xFF40916C),
                        );
                        _drawAccentSproutLeaf(
                          canvas,
                          rootCx + halfBaseW * 0.92,
                          baseY + 5,
                          math.max(7, 11 * scale),
                          math.pi * 0.22,
                          const PdfColor.fromInt(0xFF40916C),
                        );
                      }

                      // 5) Tapered organic curved wooden boughs & leafy twigs (bottom-up!)
                      for (final edge in layout.edges) {
                        final parentNode = layout.nodes[edge.fromId];
                        final childNode = layout.nodes[edge.toId];
                        if (parentNode == null || childNode == null) continue;

                        final isDimmed = focusedSet.isNotEmpty &&
                            !(focusedSet.contains(edge.fromId) &&
                                focusedSet.contains(edge.toId));

                        // Parent top (in inverted botanical Y) -> Child bottom (stem)
                        final sx = toStackX(parentNode.center.dx);
                        final sy =
                            size.y - toStackY(parentNode.rect.bottom);
                        final ex = toStackX(childNode.center.dx);
                        final ey = size.y - toStackY(childNode.rect.top);

                        final dx = ex - sx;
                        final dy = ey - sy;
                        // Organic graceful S-bough curve
                        final c1x = sx + dx * 0.14;
                        final c1y = sy + dy * 0.56;
                        final c2x = ex - dx * 0.18;
                        final c2y = sy + dy * 0.44;

                        final gen = childNode.generation;
                        final branchWidth = gen <= 2
                            ? math.max(1.8, 4.4 * scale)
                            : (gen == 3
                                ? math.max(1.3, 3.0 * scale)
                                : math.max(0.9, 1.9 * scale));
                        final branchColor = isDimmed
                            ? const PdfColor.fromInt(0xFFD5D5D5)
                            : (gen <= 3 ? barkMid : twigGreenBrown);

                        canvas
                          ..setStrokeColor(branchColor)
                          ..setLineWidth(branchWidth)
                          ..setLineCap(PdfLineCap.round)
                          ..moveTo(sx, sy)
                          ..curveTo(c1x, c1y, c2x, c2y, ex, ey)
                          ..strokePath();

                        // Draw subtle decorative sprouting leaf along longer boughs
                        if (!isDimmed && (dx.abs() + dy.abs()) > 26 * scale) {
                          final midX = 0.125 * sx +
                              0.375 * c1x +
                              0.375 * c2x +
                              0.125 * ex;
                          final midY = 0.125 * sy +
                              0.375 * c1y +
                              0.375 * c2y +
                              0.125 * ey;
                          final angle = dx >= 0 ? math.pi * 0.28 : math.pi * 0.72;
                          _drawAccentSproutLeaf(
                            canvas,
                            midX,
                            midY,
                            math.max(4.5, 8.5 * scale),
                            angle,
                            const PdfColor.fromInt(0xFF52796F),
                          );
                        }
                      }

                      // 6) Intra-family marriage botanical vine arc (heritage rose dashed)
                      for (final mar in intel.intraFamilyMarriages) {
                        final nA = layout.nodes[mar.memberAId];
                        final nB = layout.nodes[mar.memberBId];
                        if (nA == null || nB == null) continue;
                        final aOnLeft = nA.center.dx <= nB.center.dx;
                        final sx = toStackX(aOnLeft ? nA.rect.right : nA.rect.left);
                        final sy = size.y - toStackY(nA.center.dy);
                        final ex = toStackX(aOnLeft ? nB.rect.left : nB.rect.right);
                        final ey = size.y - toStackY(nB.center.dy);
                        final midX = (sx + ex) / 2;
                        final lift = math.max(12.0, 26.0 * scale);
                        final cy = math.max(sy, ey) + lift;
                        canvas
                          ..saveContext()
                          ..setLineDashPattern([3, 3])
                          ..setStrokeColor(const PdfColor.fromInt(0xFF9F3A56))
                          ..setLineWidth(math.max(0.8, 1.3 * scale))
                          ..moveTo(sx, sy)
                          ..curveTo(midX, cy, midX, cy, ex, ey)
                          ..strokePath()
                          ..restoreContext();
                      }

                      // 7) Draw vector botanical shapes for every node:
                      //    - Gen 1 Root: Carved wooden heritage plaque atop the trunk
                      //    - Gen 2+: Pointed botanical laurel leaf with midrib & veins!
                      for (final entry in layout.nodes.entries) {
                        final pos = entry.value;
                        final isDimmed = focusedSet.isNotEmpty &&
                            !focusedSet.contains(entry.key);
                        final cx = toStackX(pos.center.dx);
                        final cy = size.y - toStackY(pos.center.dy);
                        final w = pos.rect.width * scale;
                        final h = pos.rect.height * scale;

                        if (pos.generation == 1) {
                          // Root plaque on the trunk
                          final pwRect = w * 1.04;
                          final phRect = h * 0.94;
                          final rx = cx - pwRect / 2;
                          final ry = cy - phRect / 2;
                          final r = math.max(4.0, 10.0 * scale);
                          canvas
                            ..setFillColor(const PdfColor.fromInt(0xFFFFFDF7))
                            ..setStrokeColor(barkDark)
                            ..setLineWidth(math.max(1.2, 2.2 * scale))
                            ..drawRRect(rx, ry, pwRect, phRect, r, r)
                            ..fillAndStrokePath();
                          // Inner antique brass frame
                          final inset = math.max(2.0, 3.5 * scale);
                          canvas
                            ..setStrokeColor(goldAccent)
                            ..setLineWidth(math.max(0.6, 1.0 * scale))
                            ..drawRRect(
                              rx + inset,
                              ry + inset,
                              pwRect - inset * 2,
                              phRect - inset * 2,
                              math.max(2.0, r - inset),
                              math.max(2.0, r - inset),
                            )
                            ..strokePath();
                        } else {
                          final leafBaseColor = isDimmed
                              ? const PdfColor.fromInt(0xFFBDBDBD)
                              : _resolveBotanicalLeafColor(
                                  intel,
                                  entry.key,
                                  options.colorMode,
                                );
                          _drawBotanicalLeafShape(
                            canvas: canvas,
                            cx: cx,
                            cy: cy,
                            width: w * 1.08,
                            height: h * 1.04,
                            strokeColor: leafBaseColor,
                            fillColor: _blendPdf(
                              leafBaseColor,
                              PdfColors.white,
                              isDimmed ? 0.90 : 0.82,
                            ),
                            veinColor: _blendPdf(
                              leafBaseColor,
                              PdfColors.white,
                              0.62,
                            ),
                            strokeWidth: math.max(0.9, 1.6 * scale),
                          );
                        }
                      }
                    },
                  ),
                ),

                // Crisp centered Arabic text overlays positioned inside each leaf & trunk plaque
                for (final entry in layout.nodes.entries)
                  _buildBotanicalNodeText(
                    intel: intel,
                    pos: entry.value,
                    centerX: toStackX(entry.value.center.dx),
                    centerY: toStackY(entry.value.center.dy),
                    scale: scale,
                    colorMode: options.colorMode,
                    isDimmed: focusedSet.isNotEmpty &&
                        !focusedSet.contains(entry.key),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Draws a symmetrical pointed botanical laurel leaf with subtle midrib and side veins.
  static void _drawBotanicalLeafShape({
    required PdfGraphics canvas,
    required double cx,
    required double cy,
    required double width,
    required double height,
    required PdfColor strokeColor,
    required PdfColor fillColor,
    required PdfColor veinColor,
    required double strokeWidth,
  }) {
    final rx = width / 2;
    final ry = height / 2;

    // Outer pointed botanical leaf contour (left tip -> upper arch -> right tip -> lower arch)
    canvas
      ..setFillColor(fillColor)
      ..setStrokeColor(strokeColor)
      ..setLineWidth(strokeWidth)
      ..moveTo(cx - rx, cy)
      ..curveTo(
        cx - rx * 0.56,
        cy + ry * 1.18,
        cx + rx * 0.56,
        cy + ry * 1.18,
        cx + rx,
        cy,
      )
      ..curveTo(
        cx + rx * 0.56,
        cy - ry * 1.18,
        cx - rx * 0.56,
        cy - ry * 1.18,
        cx - rx,
        cy,
      )
      ..closePath()
      ..fillAndStrokePath();

    // Subtle botanical leaf veins near left & right tips (kept clear of center text!)
    canvas
      ..setStrokeColor(veinColor)
      ..setLineWidth(math.max(0.45, strokeWidth * 0.45))
      // Left tip vein
      ..moveTo(cx - rx * 0.94, cy)
      ..lineTo(cx - rx * 0.72, cy)
      ..moveTo(cx - rx * 0.80, cy)
      ..lineTo(cx - rx * 0.68, cy + ry * 0.26)
      ..moveTo(cx - rx * 0.80, cy)
      ..lineTo(cx - rx * 0.68, cy - ry * 0.26)
      // Right tip vein
      ..moveTo(cx + rx * 0.94, cy)
      ..lineTo(cx + rx * 0.72, cy)
      ..moveTo(cx + rx * 0.80, cy)
      ..lineTo(cx + rx * 0.68, cy + ry * 0.26)
      ..moveTo(cx + rx * 0.80, cy)
      ..lineTo(cx + rx * 0.68, cy - ry * 0.26)
      ..strokePath();
  }

  /// Draws a small decorative solid botanical sprout leaf along branches or trunk base.
  static void _drawAccentSproutLeaf(
    PdfGraphics canvas,
    double x,
    double y,
    double length,
    double angleRad,
    PdfColor color,
  ) {
    final cosA = math.cos(angleRad);
    final sinA = math.sin(angleRad);
    final perpX = -sinA;
    final perpY = cosA;

    final tipX = x + cosA * length;
    final tipY = y + sinA * length;
    final midX = x + cosA * length * 0.5;
    final midY = y + sinA * length * 0.5;
    final spread = length * 0.42;

    canvas
      ..setFillColor(color)
      ..moveTo(x, y)
      ..curveTo(
        midX + perpX * spread,
        midY + perpY * spread,
        midX + perpX * spread * 0.7,
        midY + perpY * spread * 0.7,
        tipX,
        tipY,
      )
      ..curveTo(
        midX - perpX * spread * 0.7,
        midY - perpY * spread * 0.7,
        midX - perpX * spread,
        midY - perpY * spread,
        x,
        y,
      )
      ..closePath()
      ..fillPath();
  }

  /// Renders legible centered Arabic typography inside a botanical leaf or trunk plaque.
  static pw.Widget _buildBotanicalNodeText({
    required BranchIntelligence intel,
    required PositionedNode pos,
    required double centerX,
    required double centerY,
    required double scale,
    required BranchColorMode colorMode,
    required bool isDimmed,
  }) {
    final m = intel.memberById[pos.memberId];
    final meta = intel.metaById[pos.memberId];
    if (m == null || meta == null) return pw.SizedBox();

    final isRoot = pos.generation == 1;
    final boxW = pos.rect.width * scale * (isRoot ? 0.92 : 0.78);
    final boxH = pos.rect.height * scale * (isRoot ? 0.82 : 0.78);
    final titleSize = ((isRoot ? 11.5 : 10.6) * scale).clamp(5.0, 11.5);
    final subSize = (7.8 * scale).clamp(4.0, 8.2);
    final leafAccent = isDimmed
        ? PdfColors.grey500
        : (isRoot
            ? const PdfColor.fromInt(0xFF8C6A32)
            : _resolveBotanicalLeafColor(intel, pos.memberId, colorMode));

    final showSecondParent = (meta.parentHasMultipleSpouses ||
            meta.isMaternalHalfBranch ||
            meta.motherLinkedFamilyName != null) &&
        meta.motherName != null &&
        meta.motherName!.isNotEmpty;

    return pw.Positioned(
      left: centerX - boxW / 2,
      top: centerY - boxH / 2,
      child: pw.Container(
        width: boxW,
        height: boxH,
        alignment: pw.Alignment.center,
        child: pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.Text(
              isRoot
                  ? (m.gender == Gender.female ? 'الأم الجامعة' : 'الجد المؤسس')
                  : meta.lineageCode,
              maxLines: 1,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontSize: subSize,
                fontWeight: pw.FontWeight.bold,
                color: leafAccent,
              ),
            ),
            pw.SizedBox(height: math.max(0.5, 1.5 * scale)),
            pw.Text(
              m.displayNameWithTitle,
              maxLines: 1,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontSize: titleSize,
                fontWeight: pw.FontWeight.bold,
                color: isDimmed
                    ? PdfColors.grey500
                    : const PdfColor.fromInt(0xFF15231B),
              ),
            ),
            if (showSecondParent)
              pw.Text(
                '${meta.secondParentPrefix}: ${meta.motherName}',
                maxLines: 1,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: subSize,
                  fontWeight: pw.FontWeight.bold,
                  color: const PdfColor.fromInt(0xFF8E4158),
                ),
              )
            else if (m.lifespanText.isNotEmpty)
              pw.Text(
                m.lifespanText,
                maxLines: 1,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: subSize,
                  color: PdfColors.grey700,
                ),
              ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _buildPdfTreeNode({
    required BranchIntelligence intel,
    required PositionedNode pos,
    required double scale,
    required double offsetX,
    required double offsetY,
    required BranchColorMode colorMode,
    required bool isDimmed,
  }) {
    final m = intel.memberById[pos.memberId];
    final meta = intel.metaById[pos.memberId];
    if (m == null || meta == null) return pw.SizedBox();

    final color = intel.resolveNodeColor(pos.memberId, colorMode, isDark: false);
    final pdfAccent =
        isDimmed ? const PdfColor.fromInt(0xFFBDBDBD) : _toPdfColor(color);
    final left = pos.rect.left * scale + offsetX;
    final top = pos.rect.top * scale + offsetY;
    final w = pos.rect.width * scale;
    final h = pos.rect.height * scale;

    final titleSize = (11.0 * scale).clamp(5.2, 11.5);
    final subSize = (8.2 * scale).clamp(4.2, 8.8);

    return pw.Positioned(
      left: left,
      top: top,
      child: pw.Container(
        width: w,
        height: h,
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          borderRadius: pw.BorderRadius.circular(math.max(3, 8 * scale)),
          border: pw.Border.all(
            color: pdfAccent,
            width: math.max(0.7, 1.4 * scale),
          ),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              padding: pw.EdgeInsets.symmetric(
                horizontal: math.max(2, 5 * scale),
                vertical: math.max(1, 2.5 * scale),
              ),
              decoration: pw.BoxDecoration(
                color: isDimmed
                    ? const PdfColor.fromInt(0xFFEEEEEE)
                    : _tint(color, 0.84),
                borderRadius: pw.BorderRadius.vertical(
                  top: pw.Radius.circular(math.max(2, 7 * scale)),
                ),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'ج${meta.generation}',
                    style: pw.TextStyle(
                      fontSize: subSize,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    meta.lineageCode,
                    style: pw.TextStyle(
                      fontSize: subSize,
                      fontWeight: pw.FontWeight.bold,
                      color: pdfAccent,
                    ),
                  ),
                ],
              ),
            ),
            pw.Expanded(
              child: pw.Padding(
                padding: pw.EdgeInsets.symmetric(
                  horizontal: math.max(2, 5 * scale),
                  vertical: math.max(1, 2 * scale),
                ),
                child: pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  children: [
                    pw.Text(
                      m.displayNameWithTitle,
                      maxLines: 1,
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: titleSize,
                        fontWeight: pw.FontWeight.bold,
                        color: isDimmed
                            ? PdfColors.grey500
                            : const PdfColor.fromInt(0xFF132A2E),
                      ),
                    ),
                    if ((meta.parentHasMultipleSpouses ||
                            meta.isMaternalHalfBranch) &&
                        meta.motherName != null &&
                        meta.motherName!.isNotEmpty)
                      pw.Text(
                        '${meta.secondParentPrefix}: ${meta.motherName}${meta.isMaternalHalfBranch ? ' (أخ لأم)' : ''}',
                        maxLines: 1,
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          fontSize: subSize,
                          fontWeight: pw.FontWeight.bold,
                          color: meta.motherBadgeColor != null
                              ? _toPdfColor(meta.motherBadgeColor!)
                              : const PdfColor.fromInt(0xFFDB2777),
                        ),
                      )
                    else if (m.lifespanText.isNotEmpty)
                      pw.Text(
                        m.lifespanText,
                        maxLines: 1,
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          fontSize: subSize,
                          color: PdfColors.grey700,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.TableRow _buildDirectoryRow(
    BranchIntelligence intel,
    FamilyMember m,
    bool isEven,
  ) {
    final meta = intel.metaById[m.id];
    final branchColor =
        meta != null ? _toPdfColor(meta.branchBaseColor) : PdfColors.black;
    final spouseNames = m.spouses.map((s) {
      final resolved = intel.resolveSpouseName(s);
      if (s.isCrossFamily) {
        return '$resolved (${s.linkedFamilyName ?? 'عائلة أخرى'})';
      }
      return s.isFromSameFamily ? '$resolved (من العائلة)' : resolved;
    }).toList();
    final motherFamTag = meta?.motherLinkedFamilyName != null
        ? ' (${meta!.motherLinkedFamilyName})'
        : '';
    final details = [
      if (meta?.motherName != null && meta!.motherName!.isNotEmpty)
        '${meta.secondParentPrefix}: ${meta.motherName}$motherFamTag${meta.isMaternalHalfBranch ? ' (أخ لأم)' : ''}',
      if (spouseNames.isNotEmpty) 'الزوج/ة: ${spouseNames.join('، ')}',
      if (m.city != null && m.city!.isNotEmpty) m.city!,
    ].join(' • ');

    return pw.TableRow(
      decoration: pw.BoxDecoration(
        color: isEven
            ? const PdfColor.fromInt(0xFFFFFFFF)
            : const PdfColor.fromInt(0xFFFBF9F4),
      ),
      children: [
        _td(details.isEmpty ? '-' : details),
        _td(
          m.lifespanText.isNotEmpty
              ? m.lifespanText
              : (m.isDeceased ? m.gender.deceasedHonorific : 'على قيد الحياة'),
        ),
        _td(meta?.fullPaternalLineage ?? m.name),
        _td(meta?.activeBranchName ?? '', color: branchColor, bold: true),
        _td(m.displayNameWithTitle, bold: true),
        _td(meta?.lineageCode ?? '', bold: true, color: branchColor),
      ],
    );
  }

  static pw.Widget _buildPageHeader({
    required String familyName,
    required String subtitle,
    required String dateStr,
    required PdfColor primaryDark,
    required PdfColor goldAccent,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: pw.BoxDecoration(
        color: primaryDark,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: goldAccent, width: 1.4),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            dateStr,
            style: const pw.TextStyle(color: PdfColors.white, fontSize: 9.5),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                familyName,
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                subtitle,
                style: pw.TextStyle(
                  color: goldAccent,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPageFooter(pw.Context ctx, String familyName) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 8),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColor.fromInt(0xFFDCD3BF), width: 0.7),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'صفحة ${ctx.pageNumber} من ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
          pw.Text(
            '$familyName • تطبيق شجرة النسب',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
        ],
      ),
    );
  }

  static pw.Widget _kpiBox(
    String label,
    String value,
    PdfColor accent,
    PdfColor bg,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: pw.BoxDecoration(
        color: bg,
        borderRadius: pw.BorderRadius.circular(9),
        border: pw.Border.all(color: accent, width: 1),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: accent,
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey800),
          ),
        ],
      ),
    );
  }

  static pw.Widget _kinshipPersonBox({
    required String label,
    required String name,
    required String lineage,
    required String branch,
    required String code,
    required PdfColor borderColor,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: borderColor),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey600),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            name,
            style: pw.TextStyle(fontSize: 13.5, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(lineage, style: const pw.TextStyle(fontSize: 10)),
          pw.SizedBox(height: 4),
          pw.Text(
            '$branch • الرمز: $code',
            style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700),
          ),
        ],
      ),
    );
  }

  static pw.Widget _th(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  static pw.Widget _td(
    String text, {
    bool bold = false,
    PdfColor? color,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 5),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color ?? PdfColors.black,
        ),
      ),
    );
  }
}
