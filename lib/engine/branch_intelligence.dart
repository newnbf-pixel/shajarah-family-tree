import 'package:material_ui/material_ui.dart';

import '../models/family_models.dart';
import '../theme/app_theme.dart';
import 'family_linker_engine.dart';

/// Analytical & logical intelligence engine for family branches, lineage codes,
/// kinship calculations, and family statistics.
class BranchIntelligence {
  BranchIntelligence({
    required this.document,
  }) {
    _buildIndex();
  }

  final FamilyTreeDocument document;

  static const List<Color> _spouseBadgePalette = [
    Color(0xFFDB2777), // Rose
    Color(0xFFD97706), // Amber
    Color(0xFF7C3AED), // Violet
    Color(0xFF0D9488), // Teal
    Color(0xFF2563EB), // Cobalt
    Color(0xFF65A30D), // Olive
  ];

  final Map<String, FamilyMember> memberById = {};
  final Map<String, List<FamilyMember>> childrenByParentId = {};
  final Map<String, MemberComputedMeta> metaById = {};
  final List<BranchSummary> branches = [];
  final List<IntraFamilyMarriage> intraFamilyMarriages = [];

  /// Returns a deterministic distinct badge color for a specific spouse of [parentId].
  Color spouseBadgeColor(String parentId, String spouseId) {
    final parent = memberById[parentId];
    if (parent == null) return _spouseBadgePalette.first;
    final idx = parent.spouses.indexWhere((s) => s.id == spouseId);
    if (idx < 0) return _spouseBadgePalette.first;
    return _spouseBadgePalette[idx % _spouseBadgePalette.length];
  }

  /// Resolves the live display name of a [SpouseInfo], staying synced if linked inside this family.
  String resolveSpouseName(SpouseInfo spouse) {
    if (!spouse.isCrossFamily && spouse.linkedMemberId != null) {
      final linked = memberById[spouse.linkedMemberId!];
      if (linked != null) return linked.displayNameWithTitle;
    }
    return spouse.name;
  }

  /// Returns direct children of [parentId] attributed to a specific [spouseId] (or unassigned if null).
  List<FamilyMember> childrenOfSpouse(String parentId, String? spouseId) {
    final kids = childrenByParentId[parentId] ?? const [];
    if (spouseId == null) {
      return kids
          .where((k) => k.motherSpouseId == null || k.motherSpouseId!.isEmpty)
          .toList();
    }
    return kids.where((k) => k.motherSpouseId == spouseId).toList();
  }

  /// Members strictly belonging to the founding root ancestor's lineage
  /// (the founding root itself and its descendants). External spouses and
  /// any unattached/non-root nodes are strictly excluded.
  List<FamilyMember> get rootLineageMembers => document.members
      .where((m) => metaById.containsKey(m.id))
      .toList(growable: false);

  /// True iff [memberId] is the founding root ancestor or traces back to it.
  bool isDescendantOfRoot(String memberId) => metaById.containsKey(memberId);

  /// Returns children within the root's lineage where [memberId] is linked as the OTHER parent.
  List<FamilyMember> childrenWhereMemberIsOtherParent(String memberId) {
    final result = <FamilyMember>[];
    for (final m in rootLineageMembers) {
      if (m.otherParentMemberId == memberId) {
        result.add(m);
        continue;
      }
      if (m.parentId != null && m.motherSpouseId != null) {
        final parent = memberById[m.parentId!];
        if (parent != null) {
          for (final sp in parent.spouses) {
            if (sp.id == m.motherSpouseId && sp.linkedMemberId == memberId) {
              result.add(m);
              break;
            }
          }
        }
      }
    }
    return result;
  }

  bool areSpouses(String aId, String bId) {
    final a = memberById[aId];
    final b = memberById[bId];
    if (a == null || b == null) return false;
    return a.spouses.any((s) => s.linkedMemberId == bId) ||
        b.spouses.any((s) => s.linkedMemberId == aId);
  }

  void _buildIndex() {
    memberById.clear();
    childrenByParentId.clear();
    metaById.clear();
    branches.clear();
    intraFamilyMarriages.clear();

    for (final m in document.members) {
      memberById[m.id] = m;
    }

    for (final m in document.members) {
      if (m.parentId != null && memberById.containsKey(m.parentId)) {
        childrenByParentId.putIfAbsent(m.parentId!, () => []).add(m);
      }
    }

    // Sort children: when parent has 2+ spouses, group siblings logically by mother first,
    // then by sortOrder / birthYear / name.
    for (final entry in childrenByParentId.entries) {
      final parent = memberById[entry.key];
      final spouseOrder = <String, int>{};
      if (parent != null && parent.spouses.length > 1) {
        for (var i = 0; i < parent.spouses.length; i++) {
          spouseOrder[parent.spouses[i].id] = i;
        }
      }

      entry.value.sort((a, b) {
        if (spouseOrder.isNotEmpty) {
          final sa = spouseOrder[a.motherSpouseId] ?? 9999;
          final sb = spouseOrder[b.motherSpouseId] ?? 9999;
          if (sa != sb) return sa.compareTo(sb);
        }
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
    // branch anchors, colors, mother attribution, and full Arabic lineage strings.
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

      // Resolve second parent attribution (mother if parent is male, father if parent is a shared mother)
      String? motherName;
      String? motherLinkedId = node.otherParentMemberId;
      String? motherLinkedFamilyId = node.otherParentFamilyId;
      String? motherLinkedFamilyName;
      Color? motherColor;
      var parentMultiSpouses = false;
      var parentIsFemale = false;
      var isMaternalHalfBranch = false;

      if (node.parentId != null) {
        final parent = memberById[node.parentId!];
        if (parent != null) {
          parentMultiSpouses = parent.spouses.length > 1;
          parentIsFemale = parent.gender == Gender.female;
          SpouseInfo? matchedSpouse;
          if (node.motherSpouseId != null) {
            for (final sp in parent.spouses) {
              if (sp.id == node.motherSpouseId) {
                matchedSpouse = sp;
                break;
              }
            }
          } else if (parent.spouses.length == 1) {
            matchedSpouse = parent.spouses.first;
          }

          if (matchedSpouse != null) {
            motherName = resolveSpouseName(matchedSpouse);
            motherLinkedId ??= matchedSpouse.linkedMemberId;
            motherLinkedFamilyId ??= matchedSpouse.linkedFamilyId;
            motherLinkedFamilyName = matchedSpouse.linkedFamilyName;
            motherColor = spouseBadgeColor(parent.id, matchedSpouse.id);
          } else if (node.paternalFatherName != null &&
              node.paternalFatherName!.trim().isNotEmpty) {
            motherName = node.paternalFatherName!.trim();
            motherColor = _spouseBadgePalette.first;
          } else if (motherLinkedId != null &&
              motherLinkedFamilyId == null &&
              memberById.containsKey(motherLinkedId)) {
            motherName = memberById[motherLinkedId]!.displayNameWithTitle;
            motherColor = _spouseBadgePalette.first;
          }

          if (parentIsFemale &&
              (parentMultiSpouses ||
                  (node.paternalFatherName != null &&
                      node.paternalFatherName!.trim().isNotEmpty))) {
            isMaternalHalfBranch = true;
          }
        }
      } else if (node.knownMotherName != null &&
          node.knownMotherName!.trim().isNotEmpty) {
        motherName = node.knownMotherName!.trim();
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
        motherName: motherName,
        motherLinkedMemberId: motherLinkedId,
        motherLinkedFamilyId: motherLinkedFamilyId,
        motherLinkedFamilyName: motherLinkedFamilyName,
        motherBadgeColor: motherColor,
        parentHasMultipleSpouses: parentMultiSpouses,
        parentIsFemale: parentIsFemale,
        isMaternalHalfBranch: isMaternalHalfBranch,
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
      activeBranchName: root.gender == Gender.female
          ? 'الأم الجامعة'
          : 'الجذر المؤسس',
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

    // Collect deduplicated intra-family marriages ONLY where BOTH spouses
    // belong to the founding root ancestor's lineage (metaById).
    final seenPairs = <String>{};
    for (final m in rootLineageMembers) {
      for (final sp in m.spouses) {
        if (sp.isCrossFamily) continue;
        final otherId = sp.linkedMemberId;
        if (otherId != null &&
            otherId != m.id &&
            metaById.containsKey(otherId)) {
          final key = m.id.compareTo(otherId) < 0
              ? '${m.id}|$otherId'
              : '$otherId|${m.id}';
          if (seenPairs.add(key)) {
            intraFamilyMarriages.add(
              IntraFamilyMarriage(
                memberAId: m.id,
                memberBId: otherId,
                notes: sp.notes,
              ),
            );
          }
        }
      }
    }
  }

  /// Builds authentic Arabic paternal lineage string: e.g. "سارة بنت خالد بن عبدالله بن منصور".
  /// When ascending into a Shared Mother (إخوة لأم), uses the branch founder's real
  /// [paternalFatherName] instead of attributing paternal lineage to the mother.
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
        // If this ancestor is a female Shared Mother and the child has a recorded father,
        // stop at the real father's name to preserve authentic Arabic paternal lineage.
        if (m.gender == Gender.female && prev != null) {
          final fatherName = _resolveFatherNameUnderFemaleParent(prev, m);
          if (fatherName != null && fatherName.isNotEmpty) {
            parts.add('$connector $fatherName');
            break;
          }
          // Even without explicit father name, mark maternal connection clearly.
          parts.add('(من الأم ${m.name})');
          break;
        }
        parts.add('$connector ${m.name}');
      }

      // If this member itself is the root of a maternal half-sibling family with paternalFatherName,
      // append their father's name when no male parent exists above them.
      if (i == reversed.length - 1 &&
          m.paternalFatherName != null &&
          m.paternalFatherName!.trim().isNotEmpty) {
        final connector = m.gender == Gender.female ? 'بنت' : 'بن';
        parts.add('$connector ${m.paternalFatherName!.trim()}');
      }
    }
    return parts.join(' ');
  }

  String? _resolveFatherNameUnderFemaleParent(
    FamilyMember child,
    FamilyMember femaleParent,
  ) {
    if (child.paternalFatherName != null &&
        child.paternalFatherName!.trim().isNotEmpty) {
      return child.paternalFatherName!.trim();
    }
    if (child.motherSpouseId != null) {
      for (final sp in femaleParent.spouses) {
        if (sp.id == child.motherSpouseId) {
          return resolveSpouseName(sp);
        }
      }
    }
    if (femaleParent.spouses.length == 1) {
      return resolveSpouseName(femaleParent.spouses.first);
    }
    return null;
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
    Color? monochromeColor,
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
      case BranchColorMode.monochrome:
        return monochromeColor ??
            (isDark ? const Color(0xFF52B788) : const Color(0xFF1B4332));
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
    final lcaIsFemale = lcaMember.gender == Gender.female;

    // Determine whether the two branches diverging at LCA share the same second parent
    // (full siblings vs paternal half-siblings لأب vs maternal half-siblings لأم).
    bool isMaternalHalfOnly = false;
    bool isPaternalHalfOnly = false;
    if (upSteps >= 1 && downSteps >= 1) {
      final branchAId = aPath[lcaIdx + 1];
      final branchBId = bPath[lcaIdx + 1];
      final branchA = memberById[branchAId];
      final branchB = memberById[branchBId];
      if (branchA != null && branchB != null) {
        if (lcaIsFemale) {
          final sameHusband = branchA.motherSpouseId != null &&
              branchB.motherSpouseId != null &&
              branchA.motherSpouseId == branchB.motherSpouseId;
          final diffFathers = branchA.paternalFatherName != null &&
              branchB.paternalFatherName != null &&
              branchA.paternalFatherName!.trim() !=
                  branchB.paternalFatherName!.trim();
          if (!sameHusband && (lcaMember.spouses.length > 1 || diffFathers)) {
            isMaternalHalfOnly = true;
          }
        } else {
          if (lcaMember.spouses.length > 1 &&
              branchA.motherSpouseId != null &&
              branchB.motherSpouseId != null &&
              branchA.motherSpouseId != branchB.motherSpouseId) {
            isPaternalHalfOnly = true;
          }
        }
      }
    }

    final bloodTitle = _describeArabicKinship(
      upSteps: upSteps,
      downSteps: downSteps,
      isToFemale: isToFemale,
      lcaIsFemale: lcaIsFemale,
      isMaternalHalfOnly: isMaternalHalfOnly,
      isPaternalHalfOnly: isPaternalHalfOnly,
    );
    final married = areSpouses(fromId, toId);
    final spouseWord = isToFemale ? 'الزوجة' : 'الزوج';
    final title = married ? '$spouseWord ($bloodTitle)' : bloodTitle;
    final lcaLabel = lcaIsFemale ? 'الجدة / الأم المشتركة' : 'الجد المشترك الأقرب';

    final explanation = married
        ? '${toMember.name} هو/هي ($spouseWord) لـ ${fromMember.name} — كما تربطهما قرابة نسب ($bloodTitle).\n'
            '$lcaLabel: ${lcaMember.displayNameWithTitle} '
            '(صعود $upSteps ${_stepWord(upSteps)}، نزول $downSteps ${_stepWord(downSteps)}).'
        : '${toMember.name} يُعدّ ($bloodTitle) بالنسبة لـ ${fromMember.name}.\n'
            '$lcaLabel: ${lcaMember.displayNameWithTitle} '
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
    bool lcaIsFemale = false,
    bool isMaternalHalfOnly = false,
    bool isPaternalHalfOnly = false,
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

    // Siblings — accurately distinguishes full (شقيق), paternal half (لأب), and maternal half (لأم)!
    if (upSteps == 1 && downSteps == 1) {
      if (isMaternalHalfOnly) {
        return isToFemale ? 'الأخت لأم' : 'الأخ لأم';
      }
      if (isPaternalHalfOnly) {
        return isToFemale ? 'الأخت لأب' : 'الأخ لأب';
      }
      return isToFemale ? 'الأخت الشقيقة' : 'الأخ الشقيق';
    }

    // Nephews / Nieces (down from sibling)
    if (upSteps == 1 && downSteps == 2) {
      if (isMaternalHalfOnly) {
        return isToFemale ? 'ابنة الأخ/الأخت لأم' : 'ابن الأخ/الأخت لأم';
      }
      return isToFemale ? 'ابنة الأخ/الأخت' : 'ابن الأخ/الأخت';
    }
    if (upSteps == 1 && downSteps == 3) {
      return isToFemale ? 'حفيدة الأخ/الأخت' : 'حفيد الأخ/الأخت';
    }

    // Uncles / Aunts
    if (upSteps == 2 && downSteps == 1) {
      if (isMaternalHalfOnly) {
        return isToFemale ? 'العمة لأم' : 'العم لأم';
      }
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
      if (isMaternalHalfOnly) {
        return isToFemale ? 'ابنة العم لأم' : 'ابن العم لأم';
      }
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

    final suffix = isMaternalHalfOnly ? ' (من جهة الأم الجامعة)' : '';
    return isToFemale
        ? 'قريبة من الدرجة ($upSteps↑ / $downSteps↓)$suffix'
        : 'قريب من الدرجة ($upSteps↑ / $downSteps↓)$suffix';
  }

  TreeStatistics computeStatistics({
    List<FamilyTreeDocument> allFamilies = const [],
  }) {
    // Strictly count ONLY members who trace back to the Founding Root Ancestor.
    // External wives/spouses and any unattached nodes are NEVER included in the family count.
    final lineageMembers = rootLineageMembers;

    var males = 0;
    var females = 0;
    var living = 0;
    var deceased = 0;
    var maxGen = 0;
    var sons = 0;
    var daughters = 0;
    final byGen = <int, int>{};
    final genSons = <int, int>{};
    final genDaughters = <int, int>{};

    // Index other saved families for optional cross-family maternal grandparent lookup
    final otherFamilyById = <String, FamilyTreeDocument>{
      for (final f in allFamilies) f.id: f,
    };

    // 1) Core counts + Similar names grouping (strictly within root lineage)
    final nameBuckets = <String, List<FamilyMember>>{};

    for (final m in lineageMembers) {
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
      if (m.parentId != null) {
        if (m.gender == Gender.male) {
          sons++;
        } else {
          daughters++;
        }
      }

      final meta = metaById[m.id];
      if (meta != null) {
        if (meta.generation > maxGen) maxGen = meta.generation;
        byGen[meta.generation] = (byGen[meta.generation] ?? 0) + 1;
        if (m.gender == Gender.male) {
          genSons[meta.generation] = (genSons[meta.generation] ?? 0) + 1;
        } else {
          genDaughters[meta.generation] =
              (genDaughters[meta.generation] ?? 0) + 1;
        }
      }

      final normKey = FamilyLinkerEngine.normalizeArabicName(m.name)
          .replaceAll(' ', '');
      if (normKey.isNotEmpty) {
        nameBuckets.putIfAbsent(normKey, () => []).add(m);
      }
    }

    final similarNameGroups = <SimilarNameGroup>[];
    for (final entry in nameBuckets.entries) {
      if (entry.value.length >= 2) {
        similarNameGroups.add(
          SimilarNameGroup(
            normalizedKey: entry.key,
            displayName: entry.value.first.name.trim(),
            members: List.unmodifiable(entry.value),
          ),
        );
      }
    }
    similarNameGroups.sort((a, b) {
      final cmp = b.count.compareTo(a.count);
      if (cmp != 0) return cmp;
      return a.displayName.compareTo(b.displayName);
    });

    // 2) Generation gender breakdown & Parent children breakdown (sons vs daughters)
    final sortedGens = byGen.keys.toList()..sort();
    final genderByGeneration = [
      for (final g in sortedGens)
        GenerationGenderStats(
          generation: g,
          sonsCount: genSons[g] ?? 0,
          daughtersCount: genDaughters[g] ?? 0,
        ),
    ];

    final childrenByParentList = <ParentChildrenStats>[];
    for (final m in lineageMembers) {
      final kids = childrenByParentId[m.id];
      if (kids == null || kids.isEmpty) continue;
      var sCount = 0;
      var dCount = 0;
      for (final k in kids) {
        if (!metaById.containsKey(k.id)) continue;
        if (k.gender == Gender.male) {
          sCount++;
        } else {
          dCount++;
        }
      }
      if (sCount + dCount == 0) continue;
      childrenByParentList.add(
        ParentChildrenStats(
          parent: m,
          sonsCount: sCount,
          daughtersCount: dCount,
        ),
      );
    }
    childrenByParentList.sort((a, b) {
      final cmp = b.total.compareTo(a.total);
      if (cmp != 0) return cmp;
      return a.parent.name.compareTo(b.parent.name);
    });

    // 3) Grandchildren statistics & identifying their grandparents (strictly root lineage)
    final grandchildRecords = <GrandchildRecord>[];
    final byGrandparentId = <String, List<GrandchildRecord>>{};

    for (final m in lineageMembers) {
      if (m.parentId == null) continue;
      final parent = memberById[m.parentId!];
      if (parent == null || !metaById.containsKey(parent.id)) continue;

      final paternalGp = (parent.parentId != null &&
              metaById.containsKey(parent.parentId!))
          ? memberById[parent.parentId!]
          : null;

      // Also identify maternal grandparent when mother is linked (same family OR another saved family)
      FamilyMember? maternalGp;
      String? maternalGpFamName;
      final meta = metaById[m.id];
      final motherId = meta?.motherLinkedMemberId;
      final motherFamId = meta?.motherLinkedFamilyId;
      if (motherId != null) {
        if (motherFamId == null) {
          final motherInTree = memberById[motherId];
          if (motherInTree?.parentId != null &&
              metaById.containsKey(motherInTree!.parentId!)) {
            final cand = memberById[motherInTree.parentId!];
            if (cand != null && cand.id != paternalGp?.id) {
              maternalGp = cand;
            }
          }
        } else {
          final otherFam = otherFamilyById[motherFamId];
          if (otherFam != null) {
            FamilyMember? motherInOther;
            for (final om in otherFam.members) {
              if (om.id == motherId) {
                motherInOther = om;
                break;
              }
            }
            if (motherInOther?.parentId != null) {
              for (final om in otherFam.members) {
                if (om.id == motherInOther!.parentId) {
                  maternalGp = om;
                  maternalGpFamName = otherFam.familyName;
                  break;
                }
              }
            }
          }
        }
      }

      // Count as a grandchild of this family only if at least one grandparent belongs to this root's lineage
      final hasRootGrandparent =
          paternalGp != null || (maternalGp != null && maternalGpFamName == null);
      if (hasRootGrandparent) {
        final rec = GrandchildRecord(
          grandchild: m,
          parent: parent,
          paternalGrandparent: paternalGp,
          maternalGrandparent: maternalGp,
          maternalGrandparentFamilyName: maternalGpFamName,
        );
        grandchildRecords.add(rec);
        if (paternalGp != null) {
          byGrandparentId.putIfAbsent(paternalGp.id, () => []).add(rec);
        }
        if (maternalGp != null &&
            maternalGpFamName == null &&
            maternalGp.id != paternalGp?.id) {
          byGrandparentId.putIfAbsent(maternalGp.id, () => []).add(rec);
        }
      }
    }

    final grandparentSummaries = <GrandparentSummary>[];
    for (final entry in byGrandparentId.entries) {
      final gp = memberById[entry.key];
      if (gp == null) continue;
      var mg = 0;
      var fg = 0;
      for (final r in entry.value) {
        if (r.grandchild.gender == Gender.male) {
          mg++;
        } else {
          fg++;
        }
      }
      grandparentSummaries.add(
        GrandparentSummary(
          grandparent: gp,
          directGrandchildren: List.unmodifiable(entry.value),
          maleGrandchildrenCount: mg,
          femaleGrandchildrenCount: fg,
        ),
      );
    }
    grandparentSummaries.sort((a, b) {
      final cmp = b.totalGrandchildren.compareTo(a.totalGrandchildren);
      if (cmp != 0) return cmp;
      return a.grandparent.name.compareTo(b.grandparent.name);
    });

    // 4) Intra-family marriages statistics (strictly where BOTH spouses descend from root)
    final intraRecords = <IntraFamilyMarriageRecord>[];
    for (final mar in intraFamilyMarriages) {
      final rawA = memberById[mar.memberAId];
      final rawB = memberById[mar.memberBId];
      if (rawA == null || rawB == null) continue;

      final memberA = (rawA.gender == Gender.female && rawB.gender == Gender.male)
          ? rawB
          : rawA;
      final memberB = identical(memberA, rawA) ? rawB : rawA;

      final kinship = computeKinship(memberA.id, memberB.id);

      final aSpouseIdsToB = memberA.spouses
          .where((s) => !s.isCrossFamily && s.linkedMemberId == memberB.id)
          .map((s) => s.id)
          .toSet();
      final bSpouseIdsToA = memberB.spouses
          .where((s) => !s.isCrossFamily && s.linkedMemberId == memberA.id)
          .map((s) => s.id)
          .toSet();

      var coupleSons = 0;
      var coupleDaughters = 0;
      for (final child in lineageMembers) {
        final underA = child.parentId == memberA.id &&
            (child.otherParentMemberId == memberB.id ||
                (child.motherSpouseId != null &&
                    aSpouseIdsToB.contains(child.motherSpouseId)));
        final underB = child.parentId == memberB.id &&
            (child.otherParentMemberId == memberA.id ||
                (child.motherSpouseId != null &&
                    bSpouseIdsToA.contains(child.motherSpouseId)));
        if (underA || underB) {
          if (child.gender == Gender.male) {
            coupleSons++;
          } else {
            coupleDaughters++;
          }
        }
      }

      intraRecords.add(
        IntraFamilyMarriageRecord(
          memberA: memberA,
          memberB: memberB,
          kinshipTitle: kinship?.relationshipTitle,
          sonsCount: coupleSons,
          daughtersCount: coupleDaughters,
          notes: mar.notes,
        ),
      );
    }

    // External spouses / wives from outside the root's family (tracked separately, NOT counted in totalMembers!)
    var externalMarriages = 0;
    for (final m in lineageMembers) {
      for (final s in m.spouses) {
        final isSameRootSpouse = s.isFromSameFamily &&
            s.linkedMemberId != null &&
            metaById.containsKey(s.linkedMemberId!);
        if (!isSameRootSpouse) {
          externalMarriages++;
        }
      }
    }

    BranchSummary? largest;
    for (final b in branches.where((b) => !b.isSubBranch)) {
      if (largest == null || b.memberCount > largest.memberCount) {
        largest = b;
      }
    }

    return TreeStatistics(
      totalMembers: lineageMembers.length,
      maleCount: males,
      femaleCount: females,
      livingCount: living,
      deceasedCount: deceased,
      totalGenerations: maxGen,
      totalBranches: branches.length,
      membersByGeneration: byGen,
      largestBranchName: largest?.title,
      largestBranchCount: largest?.memberCount ?? 0,
      sonsCount: sons,
      daughtersCount: daughters,
      genderByGeneration: genderByGeneration,
      childrenByParent: childrenByParentList,
      similarNameGroups: similarNameGroups,
      grandchildRecords: grandchildRecords,
      grandparentSummaries: grandparentSummaries,
      intraFamilyMarriageRecords: intraRecords,
      externalMarriagesCount: externalMarriages,
    );
  }

  /// Smart search across root-lineage members (name, title/kunya, branch, lineage code, city, spouse).
  List<FamilyMember> search(String query) {
    final q = query.trim().toLowerCase();
    final members = rootLineageMembers;
    if (q.isEmpty) return members;

    return members.where((m) {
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
        meta?.motherName ?? '',
        ...m.spouses.map(resolveSpouseName),
      ];
      return fields.any((f) => f.toLowerCase().contains(q));
    }).toList();
  }
}
