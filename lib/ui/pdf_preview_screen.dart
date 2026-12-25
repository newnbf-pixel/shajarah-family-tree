import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../engine/pdf_report_service.dart';
import '../models/family_models.dart';
import '../state/family_tree_controller.dart';
import '../theme/app_theme.dart';

class PdfPreviewScreen extends StatefulWidget {
  const PdfPreviewScreen({
    super.key,
    required this.controller,
    this.kinshipCertificate,
  });

  final FamilyTreeController controller;

  /// If non-null, renders a dedicated Kinship Result Certificate PDF instead of the full tree report.
  final KinshipResult? kinshipCertificate;

  @override
  State<PdfPreviewScreen> createState() => _PdfPreviewScreenState();
}

class _PdfPreviewScreenState extends State<PdfPreviewScreen> {
  bool _includeVisualTree = true;
  bool _includeDirectoryTable = true;
  bool _onlyFocusedBranch = false;
  late PdfTreeStyle _treeStyle;

  @override
  void initState() {
    super.initState();
    _includeVisualTree = widget.controller.settings.includePdfVisualTree;
    _onlyFocusedBranch = widget.controller.focusedBranchAnchorId != null;
    _treeStyle = widget.controller.pdfTreeStyle;
  }

  void _selectTreeStyle(PdfTreeStyle style) {
    setState(() => _treeStyle = style);
    widget.controller.setPdfTreeStyle(style);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isKinship = widget.kinshipCertificate != null;
    final hasFocusedBranch = widget.controller.focusedBranchAnchorId != null;
    final fileName = isKinship
        ? 'نتيجة_صلة_القرابة.pdf'
        : '${widget.controller.document.familyName.replaceAll(' ', '_')}.pdf';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isKinship
              ? 'معاينة وطباعة نتيجة القرابة PDF'
              : 'معاينة وطباعة الشجرة PDF',
        ),
      ),
      body: Column(
        children: [
          if (!isKinship)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface(isDark),
                border: Border(
                  bottom: BorderSide(
                    color: AppColors.border(isDark),
                    width: AppSizes.strokeHairline,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Direct live switcher: Rectangular vs Botanical Leaves PDF diagram
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<PdfTreeStyle>(
                      segments: const [
                        ButtonSegment(
                          value: PdfTreeStyle.rectangular,
                          icon: Icon(Icons.view_quilt_outlined, size: 17),
                          label: Text('شجرة مستطيلات'),
                        ),
                        ButtonSegment(
                          value: PdfTreeStyle.botanicalLeaves,
                          icon: Icon(Icons.eco_outlined, size: 17),
                          label: Text('أوراق شجر (نباتية)'),
                        ),
                      ],
                      selected: {_treeStyle},
                      onSelectionChanged: (s) => _selectTreeStyle(s.first),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      FilterChip(
                        label: const Text('الرسم الشجري'),
                        selected: _includeVisualTree,
                        onSelected: (v) =>
                            setState(() => _includeVisualTree = v),
                      ),
                      FilterChip(
                        label: const Text('سجل الأنساب الكامل'),
                        selected: _includeDirectoryTable,
                        onSelected: (v) =>
                            setState(() => _includeDirectoryTable = v),
                      ),
                      if (hasFocusedBranch)
                        FilterChip(
                          label: const Text('الفرع المحدد فقط'),
                          selected: _onlyFocusedBranch,
                          onSelected: (v) =>
                              setState(() => _onlyFocusedBranch = v),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          Expanded(
            child: PdfPreview(
              key: ValueKey(
                '$isKinship-$_includeVisualTree-$_includeDirectoryTable-$_onlyFocusedBranch-${_treeStyle.name}',
              ),
              pdfFileName: fileName,
              initialPageFormat: PdfPageFormat.a4,
              canChangeOrientation: false,
              canDebug: false,
              allowPrinting: true,
              allowSharing: true,
              loadingWidget: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: AppSpacing.md),
                    Text('جاري تجهيز ملف PDF للطباعة...'),
                  ],
                ),
              ),
              build: (format) {
                if (isKinship) {
                  return PdfReportService.buildKinshipCertificatePdf(
                    intel: widget.controller.intel,
                    kinship: widget.kinshipCertificate!,
                    pageFormat: format,
                  );
                }
                return PdfReportService.buildFamilyTreeReportPdf(
                  intel: widget.controller.intel,
                  pageFormat: format,
                  options: PdfReportOptions(
                    includeVisualTree: _includeVisualTree,
                    includeDirectoryTable: _includeDirectoryTable,
                    focusedBranchAnchorId: _onlyFocusedBranch
                        ? widget.controller.focusedBranchAnchorId
                        : null,
                    colorMode: widget.controller.colorMode,
                    treeStyle: _treeStyle,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
