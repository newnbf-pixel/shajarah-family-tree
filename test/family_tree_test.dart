import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';

import 'package:shajarah_app/engine/branch_intelligence.dart';
import 'package:shajarah_app/engine/pdf_report_service.dart';
import 'package:shajarah_app/engine/tree_layout_engine.dart';
import 'package:shajarah_app/main.dart';
import 'package:shajarah_app/models/family_models.dart';
import 'package:shajarah_app/state/family_tree_controller.dart';
import 'package:shajarah_app/state/sample_family_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BranchIntelligence', () {
    final doc = buildSampleFamilyTree();
    final intel = BranchIntelligence(document: doc);

    test('assigns logical lineage codes and generations accurately', () {
      expect(intel.metaById['m_root']?.lineageCode, '1');
      expect(intel.metaById['m_root']?.generation, 1);

      expect(intel.metaById['m_1']?.lineageCode, '1.1');
      expect(intel.metaById['m_1']?.generation, 2);

      expect(intel.metaById['m_1_1']?.lineageCode, '1.1.1');
      expect(intel.metaById['m_1_1']?.generation, 3);

      expect(intel.metaById['m_1_1_1']?.lineageCode, '1.1.1.1');
      expect(intel.metaById['m_1_1_1']?.generation, 4);
    });

    test('inherits primary branch and respects promoted sub-branch anchor', () {
      expect(intel.metaById['m_1_1_1']?.activeBranchId, 'm_1');
      expect(intel.metaById['m_1_1_1']?.activeBranchName, 'فرع آل عبدالله');

      // Dr. Fahad (m_2_1) is a promoted sub-branch anchor under Mohammed (m_2)
      expect(intel.metaById['m_2_1_1']?.activeBranchId, 'm_2_1');
      expect(intel.metaById['m_2_1_1']?.primaryBranchId, 'm_2');
      expect(intel.metaById['m_2_1_1']?.activeBranchName, 'فرع د. فهد (فرعي)');
    });

    test('computes authentic Arabic lineage with بن and بنت', () {
      expect(
        intel.metaById['m_1_1_1']?.fullPaternalLineage,
        'عمر بن خالد بن عبدالله بن منصور',
      );
      expect(
        intel.metaById['m_1_1_2']?.fullPaternalLineage,
        'لمى بنت خالد بن عبدالله بن منصور',
      );
    });

    test('computes exact Arabic kinship and Lowest Common Ancestor', () {
      // Khalid (m_1_1) -> Omar (m_1_1_1): Son
      final son = intel.computeKinship('m_1_1', 'm_1_1_1');
      expect(son?.relationshipTitle, 'الابن');
      expect(son?.lowestCommonAncestorId, 'm_1_1');

      // Omar (m_1_1_1) -> Saad (m_1_2): Uncle
      final uncle = intel.computeKinship('m_1_1_1', 'm_1_2');
      expect(uncle?.relationshipTitle, 'العم');
      expect(uncle?.lowestCommonAncestorId, 'm_1');

      // Khalid (m_1_1) -> Fahad (m_2_1): First cousin
      final cousin = intel.computeKinship('m_1_1', 'm_2_1');
      expect(cousin?.relationshipTitle, 'ابن العم/العمة');
      expect(cousin?.lowestCommonAncestorId, 'm_root');
    });
  });

  group('TreeLayoutEngine', () {
    final doc = buildSampleFamilyTree();
    final intel = BranchIntelligence(document: doc);

    test('lays out all visible nodes without overlaps in vertical & horizontal modes', () {
      for (final isHorizontal in [false, true]) {
        final result = TreeLayoutEngine.compute(
          intel: intel,
          collapsedNodeIds: const {},
          colorMode: BranchColorMode.byBranch,
          isDark: false,
          isHorizontal: isHorizontal,
        );

        expect(result.nodes.length, doc.members.length);
        final rects = result.nodes.values.map((n) => n.rect).toList();
        for (var i = 0; i < rects.length; i++) {
          for (var j = i + 1; j < rects.length; j++) {
            expect(
              rects[i].overlaps(rects[j]),
              isFalse,
              reason: 'Nodes $i and $j overlapped (horizontal=$isHorizontal)',
            );
          }
        }
      }
    });

    test('hides descendants cleanly when a branch is collapsed', () {
      final result = TreeLayoutEngine.compute(
        intel: intel,
        collapsedNodeIds: {'m_1'},
        colorMode: BranchColorMode.byBranch,
        isDark: false,
        isHorizontal: false,
      );
      expect(result.nodes.containsKey('m_1'), isTrue);
      expect(result.nodes['m_1']?.isCollapsed, isTrue);
      expect(result.nodes.containsKey('m_1_1'), isFalse);
      expect(result.nodes.containsKey('m_1_1_1'), isFalse);
    });
  });

  group('FamilyTreeController CRUD & JSON round-trip', () {
    test('supports adding children, upward root promotion, and JSON round-trip', () {
      final ctrl = FamilyTreeController();
      final initialCount = ctrl.document.members.length;

      final added = ctrl.addChild(
        parentId: 'm_1_1',
        name: 'عبدالرحمن',
        gender: Gender.male,
        birthYear: 2015,
      );
      expect(ctrl.document.members.length, initialCount + 1);
      expect(ctrl.intel.metaById[added.id]?.generation, 4);

      final olderRoot = ctrl.promoteNewRootAncestor(
        name: 'سليمان الكبير',
        gender: Gender.male,
        birthYear: 1890,
      );
      expect(ctrl.document.rootId, olderRoot.id);
      expect(ctrl.intel.metaById[added.id]?.generation, 5);

      final exported = ctrl.exportJsonPretty();
      ctrl.startFreshTree(familyName: 'مؤقت', rootName: 'تجربة');
      expect(ctrl.document.members.length, 1);

      final error = ctrl.importJson(exported);
      expect(error, isNull);
      expect(ctrl.document.rootId, olderRoot.id);
      expect(ctrl.document.members.length, initialCount + 2);
    });
  });

  group('PdfReportService', () {
    test('generates valid Arabic PDF bytes for full report and kinship certificate', () async {
      final intel = BranchIntelligence(document: buildSampleFamilyTree());

      final reportBytes = await PdfReportService.buildFamilyTreeReportPdf(
        intel: intel,
        pageFormat: PdfPageFormat.a4,
      );
      expect(reportBytes.length, greaterThan(5000));
      // PDF magic header "%PDF-"
      expect(String.fromCharCodes(reportBytes.take(5)), '%PDF-');

      final kinship = intel.computeKinship('m_1_1', 'm_2_1')!;
      final kinshipBytes = await PdfReportService.buildKinshipCertificatePdf(
        intel: intel,
        kinship: kinship,
        pageFormat: PdfPageFormat.a4,
      );
      expect(kinshipBytes.length, greaterThan(3000));
      expect(String.fromCharCodes(kinshipBytes.take(5)), '%PDF-');
    });
  });

  testWidgets('ShajarahApp renders main Arabic tree screen cleanly', (tester) async {
    final controller = FamilyTreeController();
    await tester.pumpWidget(ShajarahApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('شجرة آل المنصور'), findsOneWidget);
    expect(find.byIcon(Icons.picture_as_pdf_rounded), findsOneWidget);
    expect(find.text('حسب الفروع'), findsOneWidget);
  });
}
