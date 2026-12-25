import 'package:material_ui/material_ui.dart';

import '../models/family_models.dart';
import '../theme/app_theme.dart';

/// Analytical & logical intelligence engine for family branches, lineage codes,
/// kinship calculations, and family statistics.
class BranchIntelligence {
  BranchIntelligence({
    required this.document,
  }) {
    _buildIndex();
  }

  final FamilyTreeDocument document;

  final Map<String, FamilyMember> memberById = {};
  final Map<String, List<FamilyMember>> childrenByParentId = {};
  final Map<String, MemberComputedMeta> metaById = {};
  final List<BranchSummary> branches = [];

  void _buildIndex() {
    memberById.clear();
    childrenByParentId.clear();
    metaById.clear();
    branches.clear();

    for (final m in document.members) {
      memberById[m.id] = m;
    }

    for (final m in document.members) {
      if (m.parentId != null && memberById.containsKey(m.parentId)) {
        childrenByParentId.putIfAbsent(m.parentId!, () => []).add(m);
      }
    }

    // Sort children deterministically by sortOrder, then birthYear, then name.
    for (final list in childrenByParentId.values) {
      list.sort((a, b) {
        final orderCmp = a.sortOrder.compareTo(b.sortOrder);
        if (orderCmp != 0) return orderCmp;
        if (a.birthYear != null && b.birthYear != null) {
          final yearCmp = a.birthYear!.compareTo(b.birthYear!);
          if (yearCmp != 0) return yearCmp;
        }
        return a.name.compareTo(b.name);
      });
    }

    final root = memberById[document.rootId] ??
        (document.members.isNotEmpty ? document.members.first : null);
    if (root == null) return;

    // First pass: compute descendant counts bottom-up.
    final descendantCounts = <String, int>{};
    final visitedCount = <String>{};
    int countDescendants(String id) {
      if (!visitedCount.add(id)) return 0;
      final kids = childrenByParentId[id] ?? const [];
      var total = 0;
      for (final kid in kids) {
        total += 1 + countDescendants(kid.id);
      }
      descendantCounts[id] = total;
      return total;
    }

    countDescendants(root.id);

    // Track auto-color index for primary & promoted sub-branches.
    var colorCursor = 0;
    final anchorIdsInOrder = <String>[];

    // Second pass: DFS top-down to assign logical lineage codes, generations,
    // branch anchors, colors, and full Arabic lineage strings.
    final visitedDfs = <String>{};
    void walk({
      required FamilyMember node,
      required int generation,
      required String lineageCode,
      required String? primaryBranchId,
      required String? activeBranchId,
      required String activeBranchName,
      required Color branchColor,
      required int depthInsideBranch,
      required List<String> ancestorIds,
    }) {
      if (!visitedDfs.add(node.id)) return;

      var curPrimaryId = primaryBranchId;
      var curActiveId = activeBranchId;
      var curActiveName = activeBranchName;
      var curColor = branchColor;
      var curDepthInside = depthInsideBranch;

      if (generation == 1) {
        curPrimaryId = null;
        curActiveId = null;
        curActiveName = 'الجذر المؤسس';
        curColor = node.customColorValue != null
            ? Color(node.customColorValue!)
            : BranchPalette.rootGold;
        curDepthInside = 0;
      } else if (generation == 2) {
        // Every direct child of the founder anchors a Primary Branch (فرع رئيسي / فخذ).
        curPrimaryId = node.id;
        curActiveId = node.id;
        curActiveName = (node.branchTitle != null &&
                node.branchTitle!.trim().isNotEmpty)
            ? node.branchTitle!.trim()
            : 'فرع ${node.name}';
        curColor = node.customColorValue != null
            ? Color(node.customColorValue!)
            : BranchPalette.forBranchIndex(colorCursor++);
        curDepthInside = 0;
        anchorIdsInOrder.add(node.id);
      } else if (node.isBranchAnchor) {
        // User explicitly promoted a deeper member to anchor an independent Sub-Branch!
        curActiveId = node.id;
        curActiveName = (node.branchTitle != null &&
                node.branchTitle!.trim().isNotEmpty)
            ? node.branchTitle!.trim()
            : 'فرع ${node.name}';
        curColor = node.customColorValue != null
            ? Color(node.customColorValue!)
            : BranchPalette.forBranchIndex(colorCursor++);
        curDepthInside = 0;
        anchorIdsInOrder.add(node.id);
      } else {
        curDepthInside = depthInsideBranch + 1;
      }

      final pathWithSelf = [...ancestorIds, node.id];
      final fullLineage = _buildArabicLineage(pathWithSelf);
      final kids = childrenByParentId[node.id] ?? const [];

      metaById[node.id] = MemberComputedMeta(
        memberId: node.id,
        generation: generation,
        lineageCode: lineageCode,
        primaryBranchId: curPrimaryId,
        activeBranchId: curActiveId,
        activeBranchName: curActiveName,
        branchBaseColor: curColor,
        depthInsideBranch: curDepthInside,
        directChildrenCount: kids.length,
        totalDescendantsCount: descendantCounts[node.id] ?? 0,
        ancestorIds: pathWithSelf,
        fullPaternalLineage: fullLineage,
      );

      for (var i = 0; i < kids.length; i++) {
        walk(
          node: kids[i],
          generation: generation + 1,
          lineageCode: '$lineageCode.${i + 1}',
          primaryBranchId: curPrimaryId,
          activeBranchId: curActiveId,
          activeBranchName: curActiveName,
          branchColor: curColor,
          depthInsideBranch: curDepthInside,
          ancestorIds: pathWithSelf,
        );
      }
    }

    walk(
      node: root,
      generation: 1,
      lineageCode: '1',
      primaryBranchId: null,
      activeBranchId: null,
      activeBranchName: 'الجذر المؤسس',
      branchColor: BranchPalette.rootGold,
      depthInsideBranch: 0,
      ancestorIds: const [],
    );

    // Build branch summaries for all Primary Branches and promoted Sub-Branches.
    for (final anchorId in anchorIdsInOrder) {
      final anchor = memberById[anchorId];
      final anchorMeta = metaById[anchorId];
      if (anchor == null || anchorMeta == null) continue;

      final subtreeIds = getSubtreeMemberIds(anchorId);
      var living = 0;
      var maxGen = anchorMeta.generation;
      for (final sid in subtreeIds) {
        final m = memberById[sid];
        final sm = metaById[sid];
        if (m != null && !m.isDeceased) living++;
        if (sm != null && sm.generation > maxGen) maxGen = sm.generation;
      }

      branches.add(
        BranchSummary(
          anchorId: anchorId,
          title: anchorMeta.activeBranchName,
          anchorName: anchor.name,
          lineageCode: anchorMeta.lineageCode,
          color: anchorMeta.branchBaseColor,
          memberCount: subtreeIds.length,
          livingCount: living,
          maxDepth: maxGen - anchorMeta.generation + 1,
          isSubBranch: anchorMeta.generation > 2,
        ),
      );
    }
  }

  /// Builds authentic Arabic lineage string: e.g. "سارة بنت خالد بن عبدالله بن منصور".
  String _buildArabicLineage(List<String> pathRootToSelf) {
    if (pathRootToSelf.isEmpty) return '';
    final reversed = pathRootToSelf.reversed.toList();
    final parts = <String>[];
    for (var i = 0; i < reversed.length; i++) {
      final m = memberById[reversed[i]];
      if (m == null) continue;
      if (i == 0) {
        parts.add(m.name);
      } else {
        final prev = memberById[reversed[i - 1]];
        final connector =
            (prev != null && prev.gender == Gender.female) ? 'بنت' : 'بن';
        parts.add('$connector ${m.name}');
      }
    }
    return parts.join(' ');
  }

  /// Returns all member IDs inside [rootMemberId]'s subtree (including itself).
  Set<String> getSubtreeMemberIds(String rootMemberId) {
    final result = <String>{};
    void dfs(String id) {
      if (!result.add(id)) return;
      for (final child in childrenByParentId[id] ?? const <FamilyMember>[]) {
        dfs(child.id);
      }
    }

    if (memberById.containsKey(rootMemberId)) {
      dfs(rootMemberId);
    }
    return result;
  }

  /// Resolves the effective display color for a member according to the active [BranchColorMode].
  Color resolveNodeColor(
    String memberId,
    BranchColorMode mode, {
    required bool isDark,
  }) {
    final m = memberById[memberId];
    final meta = metaById[memberId];
    if (m == null || meta == null) return BranchPalette.rootGold;

    switch (mode) {
      case BranchColorMode.byBranch:
        if (meta.generation == 1) return meta.branchBaseColor;
        return BranchPalette.tonalForDepth(
          meta.branchBaseColor,
          meta.depthInsideBranch,
          isDark,
        );
      case BranchColorMode.byGeneration:
        return BranchPalette.forGeneration(meta.generation);
      case BranchColorMode.byGender:
        return m.gender == Gender.female
            ? BranchPalette.femaleColor
            : BranchPalette.maleColor;
    }
  }

  /// Computes exact Arabic kinship relationship and Lowest Common Ancestor between [fromId] and [toId].
  /// Reads as: "[to] هو `relationship` لـ [from]".
  KinshipResult? computeKinship(String fromId, String toId) {
    final fromMeta = metaById[fromId];
    final toMeta = metaById[toId];
    final fromMember = memberById[fromId];
    final toMember = memberById[toId];
    if (fromMeta == null ||
        toMeta == null ||
        fromMember == null ||
        toMember == null) {
      return null;
    }

    if (fromId == toId) {
      return KinshipResult(
        fromId: fromId,
        toId: toId,
        lowestCommonAncestorId: fromId,
        relationshipTitle: 'نفس الشخص',
        detailedExplanation: 'تم اختيار نفس الفرد (${fromMember.name}) للطرفين.',
        pathMemberIds: [fromId],
        upSteps: 0,
        downSteps: 0,
      );
    }

    final aPath = fromMeta.ancestorIds;
    final bPath = toMeta.ancestorIds;
    var commonIndex = 0;
    while (commonIndex < aPath.length &&
        commonIndex < bPath.length &&
        aPath[commonIndex] == bPath[commonIndex]) {
      commonIndex++;
    }
    final lcaIdx = commonIndex - 1;
    if (lcaIdx < 0) return null;

    final lcaId = aPath[lcaIdx];
    final lcaMember = memberById[lcaId]!;
    final upSteps = (aPath.length - 1) - lcaIdx;
    final downSteps = (bPath.length - 1) - lcaIdx;

    // Build path from -> LCA -> to.
    final upPath = aPath.sublist(lcaIdx).reversed.toList();
    final downPath = bPath.sublist(lcaIdx + 1);
    final fullPath = [...upPath, ...downPath];

    final isToFemale = toMember.gender == Gender.female;
    final title = _describeArabicKinship(
      upSteps: upSteps,
      downSteps: downSteps,
      isToFemale: isToFemale,
    );

    final explanation =
        '${toMember.name} يُعدّ ($title) بالنسبة لـ ${fromMember.name}.\n'
        'الجد المشترك الأقرب: ${lcaMember.displayNameWithTitle} '
        '(صعود $upSteps ${_stepWord(upSteps)}، نزول $downSteps ${_stepWord(downSteps)}).';

    return KinshipResult(
      fromId: fromId,
      toId: toId,
      lowestCommonAncestorId: lcaId,
      relationshipTitle: title,
      detailedExplanation: explanation,
      pathMemberIds: fullPath,
      upSteps: upSteps,
      downSteps: downSteps,
    );
  }

  String _stepWord(int n) {
    if (n == 0) return 'خطوات';
    if (n == 1) return 'جيل';
    if (n == 2) return 'جيلين';
    return 'أجيال';
  }

  String _describeArabicKinship({
    required int upSteps,
    required int downSteps,
    required bool isToFemale,
  }) {
    // Direct ancestors (downSteps == 0)
    if (downSteps == 0) {
      if (upSteps == 1) return isToFemale ? 'الأم' : 'الأب';
      if (upSteps == 2) return isToFemale ? 'الجدة' : 'الجد';
      if (upSteps == 3) return isToFemale ? 'جدة الأب' : 'جد الأب';
      return isToFemale
          ? 'الجدة العليا (الدرجة $upSteps)'
          : 'الجد الأعلى (الدرجة $upSteps)';
    }

    // Direct descendants (upSteps == 0)
    if (upSteps == 0) {
      if (downSteps == 1) return isToFemale ? 'الابنة' : 'الابن';
      if (downSteps == 2) return isToFemale ? 'الحفيدة' : 'الحفيد';
      if (downSteps == 3) return isToFemale ? 'ابنة الحفيد' : 'ابن الحفيد';
      return isToFemale
          ? 'حفيدة من الجيل $downSteps'
          : 'حفيد من الجيل $downSteps';
    }

    // Siblings
    if (upSteps == 1 && downSteps == 1) {
      return isToFemale ? 'الأخت' : 'الأخ';
    }

    // Nephews / Nieces (down from sibling)
    if (upSteps == 1 && downSteps == 2) {
      return isToFemale ? 'ابنة الأخ/الأخت' : 'ابن الأخ/الأخت';
    }
    if (upSteps == 1 && downSteps == 3) {
      return isToFemale ? 'حفيدة الأخ/الأخت' : 'حفيد الأخ/الأخت';
    }

    // Uncles / Aunts
    if (upSteps == 2 && downSteps == 1) {
      return isToFemale ? 'العمة' : 'العم';
    }
    if (upSteps == 3 && downSteps == 1) {
      return isToFemale ? 'عمة الأب' : 'عم الأب';
    }
    if (upSteps == 4 && downSteps == 1) {
      return isToFemale ? 'عمة الجد' : 'عم الجد';
    }

    // First cousins & deeper cousins
    if (upSteps == 2 && downSteps == 2) {
      return isToFemale ? 'ابنة العم/العمة' : 'ابن العم/العمة';
    }
    if (upSteps == 2 && downSteps == 3) {
      return isToFemale ? 'حفيدة العم/العمة' : 'حفيد العم/العمة';
    }
    if (upSteps == 3 && downSteps == 2) {
      return isToFemale ? 'ابنة عم الأب' : 'ابن عم الأب';
    }
    if (upSteps == 3 && downSteps == 3) {
      return isToFemale
          ? 'ابنة عم من الدرجة الثانية'
          : 'ابن عم من الدرجة الثانية';
    }

    return isToFemale
        ? 'قريبة من الدرجة ($upSteps↑ / $downSteps↓)'
        : 'قريب من الدرجة ($upSteps↑ / $downSteps↓)';
  }

  TreeStatistics computeStatistics() {
    var males = 0;
    var females = 0;
    var living = 0;
    var deceased = 0;
    var maxGen = 0;
    final byGen = <int, int>{};

    for (final m in document.members) {
      if (m.gender == Gender.male) {
        males++;
      } else {
        females++;
      }
      if (m.isDeceased) {
        deceased++;
      } else {
        living++;
      }
      final meta = metaById[m.id];
      if (meta != null) {
        if (meta.generation > maxGen) maxGen = meta.generation;
        byGen[meta.generation] = (byGen[meta.generation] ?? 0) + 1;
      }
    }

    BranchSummary? largest;
    for (final b in branches.where((b) => !b.isSubBranch)) {
      if (largest == null || b.memberCount > largest.memberCount) {
        largest = b;
      }
    }

    return TreeStatistics(
      totalMembers: document.members.length,
      maleCount: males,
      femaleCount: females,
      livingCount: living,
      deceasedCount: deceased,
      totalGenerations: maxGen,
      totalBranches: branches.length,
      membersByGeneration: byGen,
      largestBranchName: largest?.title,
      largestBranchCount: largest?.memberCount ?? 0,
    );
  }

  /// Smart search across name, title/kunya, branch name, lineage code, and city.
  List<FamilyMember> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return document.members;

    return document.members.where((m) {
      final meta = metaById[m.id];
      final fields = [
        m.name,
        m.title ?? '',
        m.city ?? '',
        m.branchTitle ?? '',
        m.notes ?? '',
        meta?.lineageCode ?? '',
        meta?.activeBranchName ?? '',
        meta?.fullPaternalLineage ?? '',
        ...m.spouses.map((s) => s.name),
      ];
      return fields.any((f) => f.toLowerCase().contains(q));
    }).toList();
  }
}
