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
  });

  final bool includeVisualTree;
  final bool includeDirectoryTable;
  final String? focusedBranchAnchorId;
  final BranchColorMode colorMode;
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
    List<FamilyTreeDocument> allFamilies = const [],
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

    final stats = intel.computeStatistics(allFamilies: allFamilies);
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
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Row(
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
                pw.SizedBox(height: 4),
                pw.Text(
                  'ملاحظة: يُحسب عدد أفراد الشجرة ممن يعودون إلى الجذر المؤسس فقط — الزوجات والأزواج من خارج العائلة (${stats.externalMarriagesCount}) غير محسوبين ضمن أفراد العائلة.',
                  style: const pw.TextStyle(
                    fontSize: 8.5,
                    color: PdfColors.grey700,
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

          // ---- Detailed Statistics 1: Sons & Daughters ----
          pw.SizedBox(height: 18),
          pw.Text(
            'إحصائية الأبناء والبنات',
            style: pw.TextStyle(
              fontSize: 13.5,
              fontWeight: pw.FontWeight.bold,
              color: primaryDark,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: pw.BoxDecoration(
              color: softSand,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: borderSand),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'الأبناء (ذكور): ${stats.sonsCount}  •  البنات (إناث): ${stats.daughtersCount}',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 10,
                    color: primaryDark,
                  ),
                ),
                pw.Text(
                  'الأحفاد: ${stats.totalGrandchildren}  •  أزواج من نفس العائلة: ${stats.intraFamilyMarriagesCount}',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 10,
                    color: goldAccent,
                  ),
                ),
              ],
            ),
          ),
          if (stats.childrenByParent.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(color: borderSand, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.0),
                1: const pw.FlexColumnWidth(1.0),
                2: const pw.FlexColumnWidth(1.0),
                3: const pw.FlexColumnWidth(2.6),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: primaryDark),
                  children: [
                    _th('الإجمالي'),
                    _th('البنات'),
                    _th('الأبناء'),
                    _th('الأب / الأم'),
                  ],
                ),
                for (var i = 0; i < stats.childrenByParent.length; i++)
                  pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: i.isEven
                          ? PdfColors.white
                          : const PdfColor.fromInt(0xFFFBF9F4),
                    ),
                    children: [
                      _td('${stats.childrenByParent[i].total}', bold: true),
                      _td('${stats.childrenByParent[i].daughtersCount}'),
                      _td('${stats.childrenByParent[i].sonsCount}'),
                      _td(
                        stats.childrenByParent[i].parent.displayNameWithTitle,
                        bold: true,
                      ),
                    ],
                  ),
              ],
            ),
          ],

          // ---- Detailed Statistics 2: Grandchildren & Grandparents ----
          pw.SizedBox(height: 18),
          pw.Text(
            'إحصائية الأحفاد وتحديد جدودهم (${stats.totalGrandchildren} حفيد)',
            style: pw.TextStyle(
              fontSize: 13.5,
              fontWeight: pw.FontWeight.bold,
              color: primaryDark,
            ),
          ),
          pw.SizedBox(height: 6),
          if (stats.grandchildRecords.isEmpty)
            pw.Text(
              'لا يوجد أحفاد مسجلون في العائلة حالياً.',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            )
          else
            pw.Table(
              border: pw.TableBorder.all(color: borderSand, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.8),
                1: const pw.FlexColumnWidth(1.6),
                2: const pw.FlexColumnWidth(1.5),
                3: const pw.FlexColumnWidth(1.7),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: primaryDark),
                  children: [
                    _th('الجد من جهة الأم'),
                    _th('الجد / الجدة (من الأب)'),
                    _th('الأب / الأم'),
                    _th('الحفيد / الحفيدة'),
                  ],
                ),
                for (var i = 0; i < stats.grandchildRecords.length; i++)
                  pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: i.isEven
                          ? PdfColors.white
                          : const PdfColor.fromInt(0xFFFBF9F4),
                    ),
                    children: [
                      _td(
                        stats.grandchildRecords[i].maternalGrandparent != null
                            ? '${stats.grandchildRecords[i].maternalGrandparent!.displayNameWithTitle}${stats.grandchildRecords[i].maternalGrandparentFamilyName != null ? ' (${stats.grandchildRecords[i].maternalGrandparentFamilyName})' : ''}'
                            : '-',
                      ),
                      _td(
                        stats.grandchildRecords[i].paternalGrandparent
                                ?.displayNameWithTitle ??
                            '-',
                        bold: true,
                        color: primaryDark,
                      ),
                      _td(stats.grandchildRecords[i].parent.displayNameWithTitle),
                      _td(
                        stats.grandchildRecords[i].grandchild.displayNameWithTitle,
                        bold: true,
                      ),
                    ],
                  ),
              ],
            ),

          // ---- Detailed Statistics 3: Similar / Repeated Names ----
          pw.SizedBox(height: 18),
          pw.Text(
            'إحصائية الأسماء المتشابهة (${stats.similarNameGroups.length} أسماء متكررة)',
            style: pw.TextStyle(
              fontSize: 13.5,
              fontWeight: pw.FontWeight.bold,
              color: primaryDark,
            ),
          ),
          pw.SizedBox(height: 6),
          if (stats.similarNameGroups.isEmpty)
            pw.Text(
              'لا توجد أسماء متشابهة أو متكررة داخل العائلة حالياً.',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            )
          else
            pw.Table(
              border: pw.TableBorder.all(color: borderSand, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(3.4),
                1: const pw.FlexColumnWidth(0.9),
                2: const pw.FlexColumnWidth(1.4),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: primaryDark),
                  children: [
                    _th('الأفراد الذين يحملون الاسم'),
                    _th('العدد'),
                    _th('الاسم المتكرر'),
                  ],
                ),
                for (var i = 0; i < stats.similarNameGroups.length; i++)
                  pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: i.isEven
                          ? PdfColors.white
                          : const PdfColor.fromInt(0xFFFBF9F4),
                    ),
                    children: [
                      _td(
                        stats.similarNameGroups[i].members
                            .map((m) =>
                                intel.metaById[m.id]?.fullPaternalLineage ??
                                m.displayNameWithTitle)
                            .join('  •  '),
                      ),
                      _td('${stats.similarNameGroups[i].count}', bold: true),
                      _td(
                        stats.similarNameGroups[i].displayName,
                        bold: true,
                        color: primaryDark,
                      ),
                    ],
                  ),
              ],
            ),

          // ---- Detailed Statistics 4: Intra-Family Marriages ----
          pw.SizedBox(height: 18),
          pw.Text(
            'إحصائية الأزواج من نفس العائلة (${stats.intraFamilyMarriagesCount} حالة)',
            style: pw.TextStyle(
              fontSize: 13.5,
              fontWeight: pw.FontWeight.bold,
              color: primaryDark,
            ),
          ),
          pw.SizedBox(height: 6),
          if (stats.intraFamilyMarriageRecords.isEmpty)
            pw.Text(
              'لا توجد حالات تزاوج مسجلة من نفس العائلة حالياً (الأزواج من خارج العائلة: ${stats.externalMarriagesCount}).',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            )
          else ...[
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: pw.BoxDecoration(
                color: softSand,
                borderRadius: pw.BorderRadius.circular(5),
                border: pw.Border.all(color: borderSand),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'ذريتهم: ${stats.intraFamilySonsCount} أبناء (ذكور) • ${stats.intraFamilyDaughtersCount} بنات (إناث)',
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: goldAccent,
                    ),
                  ),
                  pw.Text(
                    'الأفراد المرتبطون: ${stats.intraFamilyUniqueMembersCount} (${stats.intraFamilyHusbandsCount} ذكور • ${stats.intraFamilyWivesCount} إناث)',
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: primaryDark,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Table(
              border: pw.TableBorder.all(color: borderSand, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(0.8),
                1: const pw.FlexColumnWidth(0.8),
                2: const pw.FlexColumnWidth(0.95),
                3: const pw.FlexColumnWidth(1.5),
                4: const pw.FlexColumnWidth(1.5),
                5: const pw.FlexColumnWidth(1.5),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: primaryDark),
                  children: [
                    _th('الإجمالي'),
                    _th('البنات'),
                    _th('الأبناء (ذكور)'),
                    _th('صلة القرابة'),
                    _th('الزوجة'),
                    _th('الزوج'),
                  ],
                ),
                for (var i = 0; i < stats.intraFamilyMarriageRecords.length; i++)
                  pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: i.isEven
                          ? PdfColors.white
                          : const PdfColor.fromInt(0xFFFBF9F4),
                    ),
                    children: [
                      _td(
                        '${stats.intraFamilyMarriageRecords[i].childrenCount}',
                        bold: true,
                      ),
                      _td(
                        '${stats.intraFamilyMarriageRecords[i].daughtersCount}',
                      ),
                      _td(
                        '${stats.intraFamilyMarriageRecords[i].sonsCount}',
                      ),
                      _td(
                        stats.intraFamilyMarriageRecords[i].kinshipTitle ?? '-',
                        color: goldAccent,
                        bold: true,
                      ),
                      _td(
                        stats.intraFamilyMarriageRecords[i].memberB
                            .displayNameWithTitle,
                        bold: true,
                      ),
                      _td(
                        stats.intraFamilyMarriageRecords[i].memberA
                            .displayNameWithTitle,
                        bold: true,
                      ),
                    ],
                  ),
              ],
            ),
          ],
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
                'المخطط الشجري المرئي — ${intel.document.familyName}',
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
