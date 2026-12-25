import 'package:material_ui/material_ui.dart';

import '../models/family_models.dart';

/// Represents a group of 2+ families that share the same normalized Root Ancestor name.
class RootMatchGroup {
  const RootMatchGroup({
    required this.normalizedRootName,
    required this.displayRootName,
    required this.familyIds,
  });

  final String normalizedRootName;
  final String displayRootName;
  final List<String> familyIds;
}

/// Represents a match where Family B's root ancestor matches a member inside Family A.
class MemberRootLinkSuggestion {
  const MemberRootLinkSuggestion({
    required this.sourceFamilyId,
    required this.targetFamilyId,
    required this.targetMemberId,
    required this.matchedName,
  });

  final String sourceFamilyId;
  final String targetFamilyId;
  final String targetMemberId;
  final String matchedName;
}

/// Represents a group of 2+ families whose founders share ONE MOTHER (إخوة لأم).
class SharedMotherMatchGroup {
  const SharedMotherMatchGroup({
    required this.normalizedMotherName,
    required this.displayMotherName,
    required this.familyIds,
  });

  final String normalizedMotherName;
  final String displayMotherName;
  final List<String> familyIds;
}

enum FamilyMergeStrategy {
  /// Unify all selected families under a SINGLE shared root ancestor (when their roots are the same person).
  unifySameRoot,

  /// Create a NEW higher shared root ancestor above all selected families (each family becomes a primary branch).
  uniteUnderNewAncestor,

  /// Unite 2+ families whose founders share ONE MOTHER (إخوة لأم) with different fathers,
  /// preserving each family's distinct paternal lineage while linking them through the Shared Mother.
  uniteUnderSharedMother,

  /// Attach secondary families under a specific matching member in the primary family.
  attachUnderMember,
}

/// Smart Arabic name normalizer & multi-family root-linking / merging engine.
class FamilyLinkerEngine {
  FamilyLinkerEngine._();

  static final RegExp _diacritics = RegExp(
    r'[\u064B-\u065F\u0670\u0640]', // Arabic harakat + tatweel
  );

  static final List<String> _ignoredPrefixes = [
    'الشيخ ',
    'الامير ',
    'الأمير ',
    'الدكتور ',
    'المهندس ',
    'الاستاذ ',
    'الأستاذ ',
    'الجد ',
    'الجدة ',
    'الوالدة ',
    'الأم ',
    'الام ',
    'د. ',
    'م. ',
    'أ. ',
    'ا. ',
  ];

  /// Normalizes Arabic names so minor spelling/hamza/title differences still match smartly:
  /// e.g. "الشيخ إبراهيم" == "ابراهيم", "نورة" == "نوره".
  static String normalizeArabicName(String raw) {
    var s = raw.trim().replaceAll(_diacritics, '');
    s = s.replaceAll(RegExp(r'\s+'), ' ');

    for (final p in _ignoredPrefixes) {
      if (s.startsWith(p)) {
        s = s.substring(p.length).trim();
      }
    }

    s = s
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي');

    return s.toLowerCase().trim();
  }

  /// Finds all groups of 2 or more families whose Root Ancestor has the same normalized Arabic name.
  static List<RootMatchGroup> findMatchingRootGroups(
    List<FamilyTreeDocument> families,
  ) {
    final buckets = <String, List<FamilyTreeDocument>>{};
    final displayNames = <String, String>{};

    for (final fam in families) {
      final root = _rootOf(fam);
      if (root == null) continue;
      final norm = normalizeArabicName(root.name);
      if (norm.isEmpty) continue;
      buckets.putIfAbsent(norm, () => []).add(fam);
      displayNames.putIfAbsent(norm, () => root.name.trim());
    }

    final groups = <RootMatchGroup>[];
    for (final entry in buckets.entries) {
      if (entry.value.length >= 2) {
        groups.add(
          RootMatchGroup(
            normalizedRootName: entry.key,
            displayRootName: displayNames[entry.key] ?? entry.key,
            familyIds: entry.value.map((f) => f.id).toList(),
          ),
        );
      }
    }
    return groups;
  }

  /// Finds all groups of 2 or more families whose founders share the SAME MOTHER
  /// (maternal half-siblings — إخوة لأم).
  static List<SharedMotherMatchGroup> findMatchingMotherGroups(
    List<FamilyTreeDocument> families,
  ) {
    final buckets = <String, List<FamilyTreeDocument>>{};
    final displayNames = <String, String>{};

    for (final fam in families) {
      final root = _rootOf(fam);
      final motherRaw = root?.knownMotherName;
      if (motherRaw == null || motherRaw.trim().isEmpty) continue;
      final norm = normalizeArabicName(motherRaw);
      if (norm.isEmpty) continue;
      buckets.putIfAbsent(norm, () => []).add(fam);
      displayNames.putIfAbsent(norm, () => motherRaw.trim());
    }

    final groups = <SharedMotherMatchGroup>[];
    for (final entry in buckets.entries) {
      if (entry.value.length >= 2) {
        groups.add(
          SharedMotherMatchGroup(
            normalizedMotherName: entry.key,
            displayMotherName: displayNames[entry.key] ?? entry.key,
            familyIds: entry.value.map((f) => f.id).toList(),
          ),
        );
      }
    }
    return groups;
  }

  /// Finds cases where Family B's Root Ancestor matches any non-root member inside Family A
  /// (for connecting a sub-family tree directly onto a matching ancestor in a larger tree).
  static List<MemberRootLinkSuggestion> findCrossFamilyAncestorMatches(
    List<FamilyTreeDocument> families,
  ) {
    final suggestions = <MemberRootLinkSuggestion>[];
    for (final source in families) {
      final sourceRoot = _rootOf(source);
      if (sourceRoot == null) continue;
      final normSourceRoot = normalizeArabicName(sourceRoot.name);
      if (normSourceRoot.isEmpty) continue;

      for (final target in families) {
        if (target.id == source.id) continue;
        for (final member in target.members) {
          if (member.id == target.rootId) continue;
          if (normalizeArabicName(member.name) == normSourceRoot) {
            suggestions.add(
              MemberRootLinkSuggestion(
                sourceFamilyId: source.id,
                targetFamilyId: target.id,
                targetMemberId: member.id,
                matchedName: member.name,
              ),
            );
          }
        }
      }
    }
    return suggestions;
  }

  /// Merges 2 or more [families] into a single unified [FamilyTreeDocument] using [strategy].
  /// All member IDs are safely remapped to avoid any ID collisions, and each merged family's
  /// original identity is preserved as a distinct color-coded branch!
  static FamilyTreeDocument mergeFamilies({
    required List<FamilyTreeDocument> families,
    required FamilyMergeStrategy strategy,
    required String newFamilyName,
    required String newFamilyId,
    String? newSharedRootName,
    Gender newSharedRootGender = Gender.male,
    String? newSharedRootTitle,
    String? targetMemberIdInFirstFamily,
    Map<String, String> fatherNamesByFamilyId = const {},
    int Function()? idCounter,
  }) {
    assert(families.length >= 2, 'Need at least 2 families to merge.');

    var seq = 0;
    String nextId(String prefix) {
      seq++;
      final extra = idCounter != null ? idCounter() : seq;
      return '${prefix}_m_${DateTime.now().microsecondsSinceEpoch}_${seq}_$extra';
    }

    switch (strategy) {
      case FamilyMergeStrategy.unifySameRoot:
        return _mergeSameRoot(
          families: families,
          newFamilyName: newFamilyName,
          newFamilyId: newFamilyId,
          nextId: nextId,
        );
      case FamilyMergeStrategy.uniteUnderNewAncestor:
        return _mergeUnderNewRoot(
          families: families,
          newFamilyName: newFamilyName,
          newFamilyId: newFamilyId,
          sharedRootName: newSharedRootName ?? 'الجد الجامع',
          sharedRootGender: newSharedRootGender,
          sharedRootTitle: newSharedRootTitle,
          nextId: nextId,
        );
      case FamilyMergeStrategy.uniteUnderSharedMother:
        return _mergeUnderSharedMother(
          families: families,
          newFamilyName: newFamilyName,
          newFamilyId: newFamilyId,
          sharedMotherName: newSharedRootName ?? 'الأم الجامعة',
          sharedMotherTitle: newSharedRootTitle,
          fatherNamesByFamilyId: fatherNamesByFamilyId,
          nextId: nextId,
        );
      case FamilyMergeStrategy.attachUnderMember:
        return _attachUnderMember(
          families: families,
          newFamilyName: newFamilyName,
          newFamilyId: newFamilyId,
          targetMemberIdInFirstFamily: targetMemberIdInFirstFamily,
          nextId: nextId,
        );
    }
  }

  /// Unifies families that share the same Root Ancestor person.
  /// - Keeps the first family's root as the unified root (merging spouses & notes).
  /// - Every direct child of each family's root becomes a direct branch under the unified root!
  static FamilyTreeDocument _mergeSameRoot({
    required List<FamilyTreeDocument> families,
    required String newFamilyName,
    required String newFamilyId,
    required String Function(String) nextId,
  }) {
    final primary = families.first;
    final primaryRoot = _rootOf(primary)!;
    final unifiedRootId = nextId('root');

    final mergedSpouses = <SpouseInfo>[...primaryRoot.spouses];
    final seenSpouseNames =
        primaryRoot.spouses.map((s) => normalizeArabicName(s.name)).toSet();

    final notesParts = <String>[
      if (primaryRoot.notes != null && primaryRoot.notes!.trim().isNotEmpty)
        primaryRoot.notes!.trim(),
    ];

    final allMembers = <FamilyMember>[];
    var branchOrder = 0;

    for (var famIdx = 0; famIdx < families.length; famIdx++) {
      final fam = families[famIdx];
      final famRoot = _rootOf(fam);
      if (famRoot == null) continue;

      if (famIdx > 0) {
        for (final sp in famRoot.spouses) {
          final norm = normalizeArabicName(sp.name);
          if (seenSpouseNames.add(norm)) {
            mergedSpouses.add(sp.copyWith(id: nextId('sp')));
          }
        }
        if (famRoot.notes != null && famRoot.notes!.trim().isNotEmpty) {
          notesParts.add(famRoot.notes!.trim());
        }
      }

      // Build ID remapping for non-root members of this family
      final idMap = <String, String>{famRoot.id: unifiedRootId};
      for (final m in fam.members) {
        if (m.id == famRoot.id) continue;
        idMap[m.id] = nextId('m');
      }

      for (final m in fam.members) {
        if (m.id == famRoot.id) continue;
        final newParentId = m.parentId != null ? idMap[m.parentId!] : null;
        final isDirectChildOfRoot = newParentId == unifiedRootId;

        allMembers.add(
          m.copyWith(
            id: idMap[m.id]!,
            parentId: newParentId ?? unifiedRootId,
            otherParentMemberId: m.otherParentMemberId != null
                ? idMap[m.otherParentMemberId!]
                : null,
            spouses: m.spouses
                .map(
                  (s) => s.linkedMemberId != null
                      ? s.copyWith(linkedMemberId: idMap[s.linkedMemberId!])
                      : s,
                )
                .toList(),
            isBranchAnchor: isDirectChildOfRoot ? true : m.isBranchAnchor,
            branchTitle: isDirectChildOfRoot
                ? (m.branchTitle ?? 'فرع ${m.name} (${fam.familyName})')
                : m.branchTitle,
            sortOrder: isDirectChildOfRoot ? branchOrder++ : m.sortOrder,
          ),
        );
      }
    }

    final unifiedRoot = primaryRoot.copyWith(
      id: unifiedRootId,
      parentId: null,
      spouses: mergedSpouses,
      notes: notesParts.isEmpty ? null : notesParts.join(' • '),
      sortOrder: 0,
    );

    return FamilyTreeDocument(
      id: newFamilyId,
      familyName: newFamilyName.trim().isEmpty
          ? 'شجرة ${unifiedRoot.name} الموحدة'
          : newFamilyName.trim(),
      subtitle: 'شجرة موحدة من ${families.length} عوائل متشابهة الجذر',
      rootId: unifiedRootId,
      members: [unifiedRoot, ...allMembers],
      linkedSourceNames: families.map((f) => f.familyName).toList(),
    );
  }

  /// Creates a new Grand Ancestor root above all selected families so each family becomes a major branch.
  static FamilyTreeDocument _mergeUnderNewRoot({
    required List<FamilyTreeDocument> families,
    required String newFamilyName,
    required String newFamilyId,
    required String sharedRootName,
    required Gender sharedRootGender,
    String? sharedRootTitle,
    required String Function(String) nextId,
  }) {
    final grandRootId = nextId('root');
    final grandRoot = FamilyMember(
      id: grandRootId,
      name: sharedRootName.trim().isEmpty ? 'الجد الجامع' : sharedRootName.trim(),
      title: sharedRootTitle?.trim().isEmpty == true
          ? null
          : sharedRootTitle?.trim(),
      gender: sharedRootGender,
      isDeceased: true,
      notes: 'الجد الجامع لربط: ${families.map((f) => f.familyName).join('، ')}',
      sortOrder: 0,
    );

    final allMembers = <FamilyMember>[grandRoot];

    for (var i = 0; i < families.length; i++) {
      final fam = families[i];
      final famRoot = _rootOf(fam);
      if (famRoot == null) continue;

      final idMap = <String, String>{};
      for (final m in fam.members) {
        idMap[m.id] = nextId('m');
      }

      for (final m in fam.members) {
        final isFamRoot = m.id == famRoot.id;
        final hasExplicitSubBranch = !isFamRoot &&
            m.isBranchAnchor &&
            ((m.branchTitle != null && m.branchTitle!.isNotEmpty) ||
                m.customColorValue != null);
        allMembers.add(
          m.copyWith(
            id: idMap[m.id]!,
            parentId: isFamRoot ? grandRootId : idMap[m.parentId],
            isBranchAnchor: isFamRoot ? true : hasExplicitSubBranch,
            branchTitle: isFamRoot
                ? (m.branchTitle ?? fam.familyName)
                : m.branchTitle,
            sortOrder: isFamRoot ? i : m.sortOrder,
          ),
        );
      }
    }

    return FamilyTreeDocument(
      id: newFamilyId,
      familyName: newFamilyName.trim().isEmpty
          ? 'شجرة ${grandRoot.name} الجامعة'
          : newFamilyName.trim(),
      subtitle: 'تضم ${families.length} عوائل مرتبطة',
      rootId: grandRootId,
      members: allMembers,
      linkedSourceNames: families.map((f) => f.familyName).toList(),
    );
  }

  /// Unites 2 or more families whose founders share ONE MOTHER (إخوة لأم — maternal half-siblings).
  /// - Root is the Shared Mother (Gender.female) carrying each distinct husband in [spouses].
  /// - Smart & Idempotent: if any selected family ALREADY has the same female Shared Mother as its root
  ///   (e.g., when linking a 3rd or 4th family later), its existing husbands and branches are absorbed
  ///   cleanly under the single unified Shared Mother without nesting mother inside mother!
  static FamilyTreeDocument _mergeUnderSharedMother({
    required List<FamilyTreeDocument> families,
    required String newFamilyName,
    required String newFamilyId,
    required String sharedMotherName,
    String? sharedMotherTitle,
    required Map<String, String> fatherNamesByFamilyId,
    required String Function(String) nextId,
  }) {
    final cleanMotherName = sharedMotherName.trim().isEmpty
        ? 'الأم الجامعة'
        : sharedMotherName.trim();
    final normSharedMother = normalizeArabicName(cleanMotherName);

    final motherRootId = nextId('mroot');
    final husbands = <SpouseInfo>[];
    final husbandIdByNormName = <String, String>{};

    String ensureHusband(String rawFatherName, {String? notes}) {
      final clean = rawFatherName.trim();
      final norm = normalizeArabicName(clean);
      final existing = husbandIdByNormName[norm];
      if (existing != null) return existing;
      final newId = nextId('hsp');
      husbandIdByNormName[norm] = newId;
      husbands.add(
        SpouseInfo(
          id: newId,
          name: clean,
          notes: notes,
        ),
      );
      return newId;
    }

    final allMembers = <FamilyMember>[];
    var branchOrder = 0;

    for (var i = 0; i < families.length; i++) {
      final fam = families[i];
      final famRoot = _rootOf(fam);
      if (famRoot == null) continue;

      final rootIsAlreadySameMother = famRoot.gender == Gender.female &&
          normalizeArabicName(famRoot.name) == normSharedMother;

      if (rootIsAlreadySameMother) {
        // Absorb existing Shared-Mother tree cleanly without duplicating the mother!
        final oldSpouseToNewHusband = <String, String>{};
        for (final sp in famRoot.spouses) {
          oldSpouseToNewHusband[sp.id] =
              ensureHusband(sp.name, notes: sp.notes);
        }

        final idMap = <String, String>{famRoot.id: motherRootId};
        for (final m in fam.members) {
          if (m.id == famRoot.id) continue;
          idMap[m.id] = nextId('m');
        }

        for (final m in fam.members) {
          if (m.id == famRoot.id) continue;
          final mappedParent = m.parentId != null ? idMap[m.parentId!] : null;
          final isDirectChildOfMother = mappedParent == motherRootId;

          String? mappedSpouseId = m.motherSpouseId;
          if (isDirectChildOfMother) {
            if (m.motherSpouseId != null &&
                oldSpouseToNewHusband.containsKey(m.motherSpouseId)) {
              mappedSpouseId = oldSpouseToNewHusband[m.motherSpouseId];
            } else if (m.paternalFatherName != null &&
                m.paternalFatherName!.trim().isNotEmpty) {
              mappedSpouseId = ensureHusband(m.paternalFatherName!.trim());
            }
          }

          allMembers.add(
            m.copyWith(
              id: idMap[m.id]!,
              parentId: mappedParent ?? motherRootId,
              motherSpouseId: mappedSpouseId,
              otherParentMemberId: m.otherParentMemberId != null
                  ? idMap[m.otherParentMemberId!]
                  : null,
              spouses: m.spouses
                  .map(
                    (s) => s.linkedMemberId != null
                        ? s.copyWith(linkedMemberId: idMap[s.linkedMemberId!])
                        : s,
                  )
                  .toList(),
              isBranchAnchor: isDirectChildOfMother ? true : m.isBranchAnchor,
              sortOrder: isDirectChildOfMother ? branchOrder++ : m.sortOrder,
            ),
          );
        }
      } else {
        // Standard family whose founder is a maternal half-sibling child of the Shared Mother.
        final suppliedFather = fatherNamesByFamilyId[fam.id]?.trim();
        final existingFather = famRoot.paternalFatherName?.trim();
        final fatherName = (suppliedFather != null && suppliedFather.isNotEmpty)
            ? suppliedFather
            : (existingFather != null && existingFather.isNotEmpty)
                ? existingFather
                : 'والد ${famRoot.name}';

        final husbandId = ensureHusband(
          fatherName,
          notes: 'أب فرع ${fam.familyName}',
        );

        final idMap = <String, String>{};
        for (final m in fam.members) {
          idMap[m.id] = nextId('m');
        }

        for (final m in fam.members) {
          final isFamRoot = m.id == famRoot.id;
          final hasExplicitSubBranch = !isFamRoot &&
              m.isBranchAnchor &&
              ((m.branchTitle != null && m.branchTitle!.isNotEmpty) ||
                  m.customColorValue != null);

          allMembers.add(
            m.copyWith(
              id: idMap[m.id]!,
              parentId: isFamRoot ? motherRootId : idMap[m.parentId],
              motherSpouseId: isFamRoot ? husbandId : m.motherSpouseId,
              paternalFatherName:
                  isFamRoot ? fatherName : m.paternalFatherName,
              otherParentMemberId: m.otherParentMemberId != null
                  ? idMap[m.otherParentMemberId!]
                  : null,
              spouses: m.spouses
                  .map(
                    (s) => s.linkedMemberId != null
                        ? s.copyWith(linkedMemberId: idMap[s.linkedMemberId!])
                        : s,
                  )
                  .toList(),
              isBranchAnchor: isFamRoot ? true : hasExplicitSubBranch,
              branchTitle: isFamRoot
                  ? (m.branchTitle ?? fam.familyName)
                  : m.branchTitle,
              sortOrder: isFamRoot ? branchOrder++ : m.sortOrder,
            ),
          );
        }
      }
    }

    final sharedMother = FamilyMember(
      id: motherRootId,
      name: cleanMotherName,
      title: sharedMotherTitle?.trim().isEmpty == true
          ? 'الوالدة'
          : (sharedMotherTitle?.trim() ?? 'الوالدة'),
      gender: Gender.female,
      isDeceased: true,
      spouses: husbands,
      notes:
          'الأم الجامعة لربط إخوة لأم من العوائل: ${families.map((f) => f.familyName).join('، ')}',
      sortOrder: 0,
    );

    return FamilyTreeDocument(
      id: newFamilyId,
      familyName: newFamilyName.trim().isEmpty
          ? 'شجرة أبناء ${sharedMother.name} (إخوة لأم)'
          : newFamilyName.trim(),
      subtitle: 'ربط ${families.length} عوائل عبر أم واحدة (إخوة لأم)',
      rootId: motherRootId,
      members: [sharedMother, ...allMembers],
      linkedSourceNames: families.map((f) => f.familyName).toList(),
    );
  }

  /// Attaches secondary families onto [targetMemberIdInFirstFamily] inside the first family.
  /// If a secondary family's root has the same normalized name as the target member,
  /// its children are grafted directly onto the target member (avoiding duplicate person node).
  static FamilyTreeDocument _attachUnderMember({
    required List<FamilyTreeDocument> families,
    required String newFamilyName,
    required String newFamilyId,
    required String? targetMemberIdInFirstFamily,
    required String Function(String) nextId,
  }) {
    final base = families.first;
    final baseIdMap = <String, String>{};
    for (final m in base.members) {
      baseIdMap[m.id] = nextId('m');
    }

    final newRootId = baseIdMap[base.rootId]!;
    final attachTargetOldId = targetMemberIdInFirstFamily ?? base.rootId;
    final attachTargetNewId = baseIdMap[attachTargetOldId] ?? newRootId;
    final attachTargetMember = base.members.firstWhere(
      (m) => m.id == attachTargetOldId,
      orElse: () => base.members.first,
    );
    final normTargetName = normalizeArabicName(attachTargetMember.name);

    final allMembers = <FamilyMember>[
      for (final m in base.members)
        m.copyWith(
          id: baseIdMap[m.id]!,
          parentId: m.parentId != null ? baseIdMap[m.parentId!] : null,
        ),
    ];

    var childOrder = allMembers
        .where((m) => m.parentId == attachTargetNewId)
        .length;

    for (var i = 1; i < families.length; i++) {
      final fam = families[i];
      final famRoot = _rootOf(fam);
      if (famRoot == null) continue;

      final samePersonAsTarget =
          normalizeArabicName(famRoot.name) == normTargetName;

      if (samePersonAsTarget) {
        final idMap = <String, String>{famRoot.id: attachTargetNewId};
        for (final m in fam.members) {
          if (m.id == famRoot.id) continue;
          idMap[m.id] = nextId('m');
        }
        for (final m in fam.members) {
          if (m.id == famRoot.id) continue;
          final mappedParent = m.parentId != null ? idMap[m.parentId!] : null;
          final directUnderTarget = mappedParent == attachTargetNewId;
          allMembers.add(
            m.copyWith(
              id: idMap[m.id]!,
              parentId: mappedParent ?? attachTargetNewId,
              isBranchAnchor: directUnderTarget ? true : m.isBranchAnchor,
              branchTitle: directUnderTarget
                  ? (m.branchTitle ?? fam.familyName)
                  : m.branchTitle,
              sortOrder: directUnderTarget ? childOrder++ : m.sortOrder,
            ),
          );
        }
      } else {
        final idMap = <String, String>{};
        for (final m in fam.members) {
          idMap[m.id] = nextId('m');
        }
        for (final m in fam.members) {
          final isFamRoot = m.id == famRoot.id;
          allMembers.add(
            m.copyWith(
              id: idMap[m.id]!,
              parentId: isFamRoot ? attachTargetNewId : idMap[m.parentId],
              isBranchAnchor: isFamRoot ? true : m.isBranchAnchor,
              branchTitle: isFamRoot
                  ? (m.branchTitle ?? fam.familyName)
                  : m.branchTitle,
              sortOrder: isFamRoot ? childOrder++ : m.sortOrder,
            ),
          );
        }
      }
    }

    return FamilyTreeDocument(
      id: newFamilyId,
      familyName: newFamilyName.trim().isEmpty
          ? base.familyName
          : newFamilyName.trim(),
      subtitle: 'شجرة مرتبطة تضم ${families.length} عوائل',
      rootId: newRootId,
      members: allMembers,
      linkedSourceNames: families.map((f) => f.familyName).toList(),
    );
  }

  static FamilyMember? _rootOf(FamilyTreeDocument doc) {
    if (doc.members.isEmpty) return null;
    return doc.members.firstWhere(
      (m) => m.id == doc.rootId,
      orElse: () => doc.members.first,
    );
  }

  /// Helper for UI badge color on linked families.
  static Color linkedBadgeColor = const Color(0xFF0D9488);
}
