import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/branch_intelligence.dart';
import '../engine/family_linker_engine.dart';
import '../models/family_models.dart';

class FamilyTreeController extends ChangeNotifier {
  static const String _workspaceStorageKey = 'shajarah_workspace_v2';
  static const String _darkModeKey = 'shajarah_dark_mode_v2';
  static const String _pdfTreeStyleKey = 'shajarah_pdf_tree_style_v1';
  static const String _settingsStorageKey = 'shajarah_app_settings_v1';
  static const String _lastBackupKey = 'shajarah_last_backup_iso_v1';

  static const FamilyTreeDocument _emptyDoc = FamilyTreeDocument(
    id: '_empty',
    familyName: 'شجرة النسب',
    rootId: '',
    members: [],
  );

  final List<FamilyTreeDocument> _families = [];
  String? _activeFamilyId;
  BranchIntelligence _intel = BranchIntelligence(document: _emptyDoc);
  List<RootMatchGroup> _rootMatchGroups = const [];
  List<SharedMotherMatchGroup> _sharedMotherMatchGroups = const [];
  List<MemberRootLinkSuggestion> _crossFamilyMatches = const [];

  AppSettings _settings = const AppSettings();
  TreeViewMode _viewMode = TreeViewMode.verticalTree;
  PdfTreeStyle _pdfTreeStyle = PdfTreeStyle.rectangular;
  bool _isInitialized = false;
  DateTime? _lastBackupAt;
  bool _hasChangesSinceBackup = false;

  final Set<String> _collapsedNodeIds = {};
  String? _selectedMemberId;
  String? _focusedBranchAnchorId;
  KinshipResult? _activeKinship;

  /// One-shot callback hooks for the canvas camera.
  void Function(String memberId)? onRequestFocusNode;
  void Function()? onRequestFitAll;

  List<FamilyTreeDocument> get families => List.unmodifiable(_families);
  bool get hasFamilies => _families.isNotEmpty;
  bool get hasActiveFamily =>
      _activeFamilyId != null &&
      _families.any((f) => f.id == _activeFamilyId);

  FamilyTreeDocument get document {
    if (_activeFamilyId != null) {
      for (final f in _families) {
        if (f.id == _activeFamilyId) return f;
      }
    }
    return _families.isNotEmpty ? _families.first : _emptyDoc;
  }

  BranchIntelligence get intel => _intel;
  List<RootMatchGroup> get rootMatchGroups => _rootMatchGroups;
  List<SharedMotherMatchGroup> get sharedMotherMatchGroups =>
      _sharedMotherMatchGroups;
  List<MemberRootLinkSuggestion> get crossFamilyMatches => _crossFamilyMatches;

  /// Active smart notifications respecting user's Notification settings.
  bool get hasSmartLinkSuggestions =>
      (_settings.notifyRootMatches && _rootMatchGroups.isNotEmpty) ||
      (_settings.notifyMotherMatches && _sharedMotherMatchGroups.isNotEmpty) ||
      (_settings.notifyCrossMatches && _crossFamilyMatches.isNotEmpty);

  bool get shouldShowBackupReminder =>
      _settings.notifyBackupReminder &&
      hasFamilies &&
      _hasChangesSinceBackup;

  DateTime? get lastBackupAt => _lastBackupAt;

  AppSettings get settings => _settings;
  BranchColorMode get colorMode => _settings.colorMode;
  TreeViewMode get viewMode =>
      _settings.showVisualTree ? _viewMode : TreeViewMode.outlineList;
  TreeViewMode get rawViewMode => _viewMode;
  PdfTreeStyle get pdfTreeStyle => _pdfTreeStyle;
  bool get isDarkMode => _settings.themePreference == AppThemePreference.dark;
  bool get showMarriageArcs => _settings.showMarriageArcs;
  bool get isInitialized => _isInitialized;

  Color activeAccentColor(bool isDark) => isDark
      ? _settings.accentPreset.darkPrimary
      : _settings.accentPreset.lightPrimary;

  Set<String> get collapsedNodeIds => Set.unmodifiable(_collapsedNodeIds);
  String? get selectedMemberId => _selectedMemberId;
  String? get focusedBranchAnchorId => _focusedBranchAnchorId;
  KinshipResult? get activeKinship => _activeKinship;

  FamilyTreeDocument? familyById(String id) {
    for (final f in _families) {
      if (f.id == id) return f;
    }
    return null;
  }

  Set<String> get highlightedPathIds {
    if (_activeKinship != null) {
      return _activeKinship!.pathMemberIds.toSet();
    }
    if (_selectedMemberId != null) {
      return _intel.metaById[_selectedMemberId!]?.ancestorIds.toSet() ??
          const {};
    }
    return const {};
  }

  Set<String> get focusedBranchMemberIds {
    if (_focusedBranchAnchorId == null) return const {};
    final subtree = _intel.getSubtreeMemberIds(_focusedBranchAnchorId!);
    final anchorMeta = _intel.metaById[_focusedBranchAnchorId!];
    if (anchorMeta != null) {
      subtree.addAll(anchorMeta.ancestorIds);
    }
    return subtree;
  }

  /// Initializes the workspace. Starts completely empty on first launch (NO pre-populated fake data).
  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final legacyDark = prefs.getBool(_darkModeKey) ?? false;
      final savedSettingsJson = prefs.getString(_settingsStorageKey);
      if (savedSettingsJson != null && savedSettingsJson.trim().isNotEmpty) {
        final decodedSettings = jsonDecode(savedSettingsJson);
        if (decodedSettings is Map<String, dynamic>) {
          _settings = AppSettings.fromJson(decodedSettings);
        }
      } else if (legacyDark) {
        _settings = _settings.copyWith(
          themePreference: AppThemePreference.dark,
        );
      }
      _pdfTreeStyle = PdfTreeStyle.fromString(prefs.getString(_pdfTreeStyleKey));
      final savedBackupIso = prefs.getString(_lastBackupKey);
      if (savedBackupIso != null && savedBackupIso.isNotEmpty) {
        _lastBackupAt = DateTime.tryParse(savedBackupIso);
      }
      final savedJson = prefs.getString(_workspaceStorageKey);
      if (savedJson != null && savedJson.trim().isNotEmpty) {
        final decoded = jsonDecode(savedJson);
        if (decoded is Map<String, dynamic>) {
          final rawList = decoded['families'] as List<dynamic>? ?? const [];
          _families
            ..clear()
            ..addAll(
              rawList
                  .whereType<Map<String, dynamic>>()
                  .map(FamilyTreeDocument.fromJson)
                  .where((f) => f.members.isNotEmpty),
            );
          final savedActive = decoded['activeFamilyId']?.toString();
          if (savedActive != null &&
              _families.any((f) => f.id == savedActive)) {
            _activeFamilyId = savedActive;
          } else if (_families.isNotEmpty) {
            _activeFamilyId = _families.first.id;
          }
        }
      }
    } catch (_) {
      // Safe clean start on any storage error.
    }
    _rebuildAll();
    _isInitialized = true;
    notifyListeners();
  }

  void _rebuildAll() {
    if (_activeFamilyId == null && _families.isNotEmpty) {
      _activeFamilyId = _families.first.id;
    } else if (_activeFamilyId != null &&
        !_families.any((f) => f.id == _activeFamilyId)) {
      _activeFamilyId = _families.isNotEmpty ? _families.first.id : null;
    }

    _intel = BranchIntelligence(document: document);
    _rootMatchGroups = FamilyLinkerEngine.findMatchingRootGroups(_families);
    _sharedMotherMatchGroups =
        FamilyLinkerEngine.findMatchingMotherGroups(_families);
    _crossFamilyMatches =
        FamilyLinkerEngine.findCrossFamilyAncestorMatches(_families);

    if (_selectedMemberId != null &&
        !_intel.memberById.containsKey(_selectedMemberId)) {
      _selectedMemberId = null;
    }
    if (_focusedBranchAnchorId != null &&
        !_intel.memberById.containsKey(_focusedBranchAnchorId)) {
      _focusedBranchAnchorId = null;
    }
    if (_activeKinship != null) {
      if (!_intel.memberById.containsKey(_activeKinship!.fromId) ||
          !_intel.memberById.containsKey(_activeKinship!.toId)) {
        _activeKinship = null;
      } else {
        _activeKinship = _intel.computeKinship(
          _activeKinship!.fromId,
          _activeKinship!.toId,
        );
      }
    }
  }

  void _replaceActiveDocument(FamilyTreeDocument updated) {
    final idx = _families.indexWhere((f) => f.id == updated.id);
    if (idx >= 0) {
      _families[idx] = updated;
    } else {
      _families.add(updated);
      _activeFamilyId = updated.id;
    }
    _hasChangesSinceBackup = true;
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = {
        'version': 2,
        'activeFamilyId': _activeFamilyId,
        'families': _families.map((f) => f.toJson()).toList(),
      };
      await prefs.setString(_workspaceStorageKey, jsonEncode(payload));
      await prefs.setBool(_darkModeKey, isDarkMode);
      await prefs.setString(_pdfTreeStyleKey, _pdfTreeStyle.name);
      await prefs.setString(_settingsStorageKey, jsonEncode(_settings.toJson()));
      if (_lastBackupAt != null) {
        await prefs.setString(_lastBackupKey, _lastBackupAt!.toIso8601String());
      }
    } catch (_) {
      // Ignore persistence errors in test environments.
    }
  }

  int _idSeq = 0;
  String _generateId(String prefix) {
    _idSeq++;
    final ts = DateTime.now().microsecondsSinceEpoch;
    final rand = math.Random().nextInt(9999);
    return '${prefix}_${ts}_${_idSeq}_$rand';
  }

  // ---- Multi-Family Management ----

  /// Creates a brand-new family starting from its root ancestor (and optional initial children).
  FamilyTreeDocument createFamily({
    required String familyName,
    required String rootName,
    String? rootTitle,
    String? rootFatherName,
    String? rootMotherName,
    Gender rootGender = Gender.male,
    int? rootBirthYear,
    bool rootIsDeceased = false,
    String? city,
    String? spouseName,
    List<String> initialChildrenNames = const [],
  }) {
    final famId = _generateId('fam');
    final rootId = _generateId('m');
    final cleanFamilyName = familyName.trim().isEmpty
        ? 'عائلة ${rootName.trim()}'
        : familyName.trim();

    final rootMember = FamilyMember(
      id: rootId,
      name: rootName.trim(),
      title: _cleanOptional(rootTitle),
      paternalFatherName: _cleanOptional(rootFatherName),
      knownMotherName: _cleanOptional(rootMotherName),
      gender: rootGender,
      birthYear: rootBirthYear,
      isDeceased: rootIsDeceased,
      city: _cleanOptional(city),
      spouses: spouseName != null && spouseName.trim().isNotEmpty
          ? [SpouseInfo(id: _generateId('sp'), name: spouseName.trim())]
          : const [],
    );

    final members = <FamilyMember>[rootMember];
    for (var i = 0; i < initialChildrenNames.length; i++) {
      final childName = initialChildrenNames[i].trim();
      if (childName.isEmpty) continue;
      members.add(
        FamilyMember(
          id: _generateId('m'),
          name: childName,
          gender: Gender.male,
          parentId: rootId,
          isBranchAnchor: true,
          sortOrder: i,
        ),
      );
    }

    final doc = FamilyTreeDocument(
      id: famId,
      familyName: cleanFamilyName,
      rootId: rootId,
      members: members,
    );

    _families.insert(0, doc);
    _activeFamilyId = famId;
    _collapsedNodeIds.clear();
    _selectedMemberId = rootId;
    _focusedBranchAnchorId = null;
    _activeKinship = null;
    _rebuildAll();
    notifyListeners();
    _persist();
    return doc;
  }

  void selectFamily(String familyId) {
    if (_activeFamilyId == familyId) return;
    if (!_families.any((f) => f.id == familyId)) return;
    _activeFamilyId = familyId;
    _collapsedNodeIds.clear();
    _selectedMemberId = null;
    _focusedBranchAnchorId = null;
    _activeKinship = null;
    _rebuildAll();
    notifyListeners();
    _persist();
  }

  void deleteFamily(String familyId) {
    _families.removeWhere((f) => f.id == familyId);
    if (_activeFamilyId == familyId) {
      _activeFamilyId = _families.isNotEmpty ? _families.first.id : null;
      _collapsedNodeIds.clear();
      _selectedMemberId = null;
      _focusedBranchAnchorId = null;
      _activeKinship = null;
    }
    _rebuildAll();
    notifyListeners();
    _persist();
  }

  /// Links or merges 2+ families into one unified tree (matching root, shared higher ancestor,
  /// shared mother for maternal half-siblings, or attaching under a member).
  FamilyTreeDocument? linkOrMergeFamilies({
    required List<String> familyIds,
    required FamilyMergeStrategy strategy,
    required String unifiedFamilyName,
    String? newSharedRootName,
    Gender newSharedRootGender = Gender.male,
    String? newSharedRootTitle,
    String? targetMemberIdInFirstFamily,
    Map<String, String> fatherNamesByFamilyId = const {},
    bool keepOriginalFamilies = false,
  }) {
    final selected = <FamilyTreeDocument>[];
    for (final id in familyIds) {
      final f = familyById(id);
      if (f != null) selected.add(f);
    }
    if (selected.length < 2) return null;

    final merged = FamilyLinkerEngine.mergeFamilies(
      families: selected,
      strategy: strategy,
      newFamilyName: unifiedFamilyName,
      newFamilyId: _generateId('fam'),
      newSharedRootName: newSharedRootName,
      newSharedRootGender: newSharedRootGender,
      newSharedRootTitle: newSharedRootTitle,
      targetMemberIdInFirstFamily: targetMemberIdInFirstFamily,
      fatherNamesByFamilyId: fatherNamesByFamilyId,
      idCounter: () => ++_idSeq,
    );

    if (!keepOriginalFamilies) {
      final removeSet = familyIds.toSet();
      _families.removeWhere((f) => removeSet.contains(f.id));
    }

    _families.insert(0, merged);
    _activeFamilyId = merged.id;
    _collapsedNodeIds.clear();
    _selectedMemberId = merged.rootId;
    _focusedBranchAnchorId = null;
    _activeKinship = null;
    _rebuildAll();
    notifyListeners();
    _persist();
    return merged;
  }

  // ---- View, Display & Settings Controls ----

  void updateSettings(AppSettings next) {
    _settings = next;
    notifyListeners();
    _persist();
  }

  void resetSettings() {
    _settings = const AppSettings();
    _viewMode = TreeViewMode.verticalTree;
    _pdfTreeStyle = PdfTreeStyle.rectangular;
    notifyListeners();
    _persist();
  }

  void setColorMode(BranchColorMode mode) {
    if (_settings.colorMode == mode) return;
    _settings = _settings.copyWith(colorMode: mode);
    notifyListeners();
    _persist();
  }

  void setViewMode(TreeViewMode mode) {
    if (_viewMode == mode && _settings.showVisualTree) return;
    _viewMode = mode;
    if (mode != TreeViewMode.outlineList && !_settings.showVisualTree) {
      _settings = _settings.copyWith(showVisualTree: true);
    }
    notifyListeners();
    _persist();
  }

  void setPdfTreeStyle(PdfTreeStyle style) {
    if (_pdfTreeStyle == style) return;
    _pdfTreeStyle = style;
    notifyListeners();
    _persist();
  }

  void toggleDarkMode() {
    final next = isDarkMode
        ? AppThemePreference.light
        : AppThemePreference.dark;
    _settings = _settings.copyWith(themePreference: next);
    notifyListeners();
    _persist();
  }

  void markBackupCompleted() {
    _lastBackupAt = DateTime.now();
    _hasChangesSinceBackup = false;
    notifyListeners();
    _persist();
  }

  void selectMember(String? memberId, {bool focusCanvas = false}) {
    _selectedMemberId = memberId;
    if (memberId != null) {
      expandPathToMember(memberId, notify: false);
    }
    notifyListeners();
    if (focusCanvas && memberId != null) {
      onRequestFocusNode?.call(memberId);
    }
  }

  void focusBranch(String? anchorId) {
    if (_focusedBranchAnchorId == anchorId) {
      _focusedBranchAnchorId = null;
    } else {
      _focusedBranchAnchorId = anchorId;
      if (anchorId != null) {
        expandPathToMember(anchorId, notify: false);
        _collapsedNodeIds.remove(anchorId);
      }
    }
    notifyListeners();
    if (_focusedBranchAnchorId != null) {
      onRequestFocusNode?.call(_focusedBranchAnchorId!);
    } else {
      onRequestFitAll?.call();
    }
  }

  void clearBranchFocus() {
    if (_focusedBranchAnchorId == null) return;
    _focusedBranchAnchorId = null;
    notifyListeners();
  }

  void setKinshipComparison(String fromId, String toId) {
    final result = _intel.computeKinship(fromId, toId);
    _activeKinship = result;
    if (result != null) {
      expandPathToMember(fromId, notify: false);
      expandPathToMember(toId, notify: false);
    }
    notifyListeners();
    if (result != null) {
      onRequestFocusNode?.call(result.lowestCommonAncestorId);
    }
  }

  void clearKinshipComparison() {
    if (_activeKinship == null) return;
    _activeKinship = null;
    notifyListeners();
  }

  // ---- Scalability / Collapse Controls ----

  void toggleCollapse(String memberId) {
    if (_collapsedNodeIds.contains(memberId)) {
      _collapsedNodeIds.remove(memberId);
    } else {
      _collapsedNodeIds.add(memberId);
    }
    notifyListeners();
  }

  void expandAll() {
    _collapsedNodeIds.clear();
    notifyListeners();
  }

  void collapseToGeneration(int maxVisibleGeneration) {
    _collapsedNodeIds.clear();
    for (final m in document.members) {
      final meta = _intel.metaById[m.id];
      if (meta != null &&
          meta.generation >= maxVisibleGeneration &&
          meta.directChildrenCount > 0) {
        _collapsedNodeIds.add(m.id);
      }
    }
    notifyListeners();
    onRequestFitAll?.call();
  }

  void expandPathToMember(String memberId, {bool notify = true}) {
    final meta = _intel.metaById[memberId];
    if (meta == null) return;
    var changed = false;
    for (final ancestorId in meta.ancestorIds) {
      if (ancestorId != memberId && _collapsedNodeIds.remove(ancestorId)) {
        changed = true;
      }
    }
    if (changed && notify) {
      notifyListeners();
    }
  }

  // ---- Member CRUD Operations (on Active Family) ----

  void updateFamilyMeta({required String familyName, String? subtitle}) {
    if (!hasActiveFamily) return;
    final updated = document.copyWith(
      familyName: familyName.trim().isEmpty ? 'شجرة العائلة' : familyName.trim(),
      subtitle: subtitle?.trim(),
    );
    _replaceActiveDocument(updated);
    _rebuildAll();
    notifyListeners();
    _persist();
  }

  void toggleMarriageArcs() {
    _settings = _settings.copyWith(showMarriageArcs: !_settings.showMarriageArcs);
    notifyListeners();
    _persist();
  }

  FamilyMember addChild({
    required String parentId,
    required String name,
    required Gender gender,
    String? motherSpouseId,
    String? title,
    int? birthYear,
    int? deathYear,
    bool isDeceased = false,
    String? city,
    String? phone,
    String? notes,
    bool isBranchAnchor = false,
    String? branchTitle,
    int? customColorValue,
  }) {
    final existingKids = _intel.childrenByParentId[parentId] ?? const [];
    final isPrimaryBranch = parentId == document.rootId;
    final parent = _intel.memberById[parentId];

    // Resolve effective motherSpouseId (if parent has exactly 1 spouse & none passed, link automatically)
    String? resolvedMotherSpouseId = _cleanOptional(motherSpouseId);
    if (resolvedMotherSpouseId == null &&
        parent != null &&
        parent.spouses.length == 1) {
      resolvedMotherSpouseId = parent.spouses.first.id;
    }

    String? otherParentId;
    String? otherParentFamId;
    if (resolvedMotherSpouseId != null && parent != null) {
      for (final sp in parent.spouses) {
        if (sp.id == resolvedMotherSpouseId && sp.linkedMemberId != null) {
          otherParentId = sp.linkedMemberId;
          otherParentFamId = sp.linkedFamilyId;
          break;
        }
      }
    }

    final newMember = FamilyMember(
      id: _generateId('m'),
      name: name.trim(),
      gender: gender,
      parentId: parentId,
      motherSpouseId: resolvedMotherSpouseId,
      otherParentMemberId: otherParentId,
      otherParentFamilyId: otherParentFamId,
      title: _cleanOptional(title),
      birthYear: birthYear,
      deathYear: isDeceased ? deathYear : null,
      isDeceased: isDeceased,
      city: _cleanOptional(city),
      phone: _cleanOptional(phone),
      notes: _cleanOptional(notes),
      isBranchAnchor: isPrimaryBranch || isBranchAnchor,
      branchTitle: _cleanOptional(branchTitle),
      customColorValue: customColorValue,
      sortOrder: existingKids.length,
    );

    _replaceActiveDocument(
      document.copyWith(members: [...document.members, newMember]),
    );
    _collapsedNodeIds.remove(parentId);
    _selectedMemberId = newMember.id;
    _rebuildAll();
    notifyListeners();
    _persist();
    onRequestFocusNode?.call(newMember.id);
    return newMember;
  }

  FamilyMember promoteNewRootAncestor({
    required String name,
    required Gender gender,
    String? title,
    int? birthYear,
    int? deathYear,
    bool isDeceased = true,
    String? city,
    String? notes,
  }) {
    final oldRootId = document.rootId;
    final newRoot = FamilyMember(
      id: _generateId('m'),
      name: name.trim(),
      gender: gender,
      parentId: null,
      title: _cleanOptional(title),
      birthYear: birthYear,
      deathYear: isDeceased ? deathYear : null,
      isDeceased: isDeceased,
      city: _cleanOptional(city),
      notes: _cleanOptional(notes),
      sortOrder: 0,
    );

    final updatedMembers = document.members.map((m) {
      if (m.id == oldRootId) {
        return m.copyWith(
          parentId: newRoot.id,
          isBranchAnchor: true,
          branchTitle: m.branchTitle ?? 'فرع ${m.name}',
        );
      }
      final hasExplicitCustom = m.isBranchAnchor &&
          ((m.branchTitle != null && m.branchTitle!.isNotEmpty) ||
              m.customColorValue != null);
      if (m.isBranchAnchor && !hasExplicitCustom) {
        return m.copyWith(isBranchAnchor: false);
      }
      return m;
    }).toList();

    _replaceActiveDocument(
      document.copyWith(
        rootId: newRoot.id,
        members: [newRoot, ...updatedMembers],
      ),
    );
    _selectedMemberId = newRoot.id;
    _focusedBranchAnchorId = null;
    _rebuildAll();
    notifyListeners();
    _persist();
    onRequestFocusNode?.call(newRoot.id);
    return newRoot;
  }

  /// Directly adds a maternal half-brother or half-sister (أخ/أخت لأم) alongside the current root!
  /// - If the current root is already a Shared Mother (Gender.female), adds the new half-sibling
  ///   branch directly under her with their own father.
  /// - Otherwise, promotes the Shared Mother above the current root and places BOTH the current root
  ///   and the new half-sibling side-by-side as distinct color-coded maternal half-sibling branches!
  FamilyMember addMaternalHalfSiblingToRoot({
    required String sharedMotherName,
    required String siblingName,
    Gender siblingGender = Gender.male,
    String? siblingFatherName,
    String? currentRootFatherName,
  }) {
    final currentRoot = _intel.memberById[document.rootId]!;
    final cleanSiblingName = siblingName.trim();
    final cleanSiblingFather =
        _cleanOptional(siblingFatherName) ?? 'والد $cleanSiblingName';

    if (currentRoot.gender == Gender.female) {
      // Current root is ALREADY the Shared Mother! Add husband + new child branch directly.
      final existingKids = _intel.childrenByParentId[currentRoot.id] ?? const [];
      var husbandId = '';
      final normFather =
          FamilyLinkerEngine.normalizeArabicName(cleanSiblingFather);
      for (final sp in currentRoot.spouses) {
        if (FamilyLinkerEngine.normalizeArabicName(sp.name) == normFather) {
          husbandId = sp.id;
          break;
        }
      }
      var updatedMother = currentRoot;
      if (husbandId.isEmpty) {
        husbandId = _generateId('hsp');
        updatedMother = currentRoot.copyWith(
          spouses: [
            ...currentRoot.spouses,
            SpouseInfo(id: husbandId, name: cleanSiblingFather),
          ],
        );
      }

      final newSibling = FamilyMember(
        id: _generateId('m'),
        name: cleanSiblingName,
        gender: siblingGender,
        parentId: currentRoot.id,
        motherSpouseId: husbandId,
        paternalFatherName: cleanSiblingFather,
        isBranchAnchor: true,
        branchTitle: 'فرع $cleanSiblingName',
        sortOrder: existingKids.length,
      );

      final updatedMembers = [
        for (final m in document.members)
          if (m.id == currentRoot.id) updatedMother else m,
        newSibling,
      ];
      _replaceActiveDocument(document.copyWith(members: updatedMembers));
      _selectedMemberId = newSibling.id;
      _rebuildAll();
      notifyListeners();
      _persist();
      onRequestFocusNode?.call(newSibling.id);
      return newSibling;
    }

    // Current root is a founder (male/other) -> promote Shared Mother above him & add his maternal half-sibling!
    final motherId = _generateId('mroot');
    final curFather = _cleanOptional(currentRootFatherName) ??
        currentRoot.paternalFatherName ??
        'والد ${currentRoot.name}';
    final h1Id = _generateId('hsp');
    final h2Id = _generateId('hsp');

    final mother = FamilyMember(
      id: motherId,
      name: sharedMotherName.trim().isEmpty
          ? 'الأم الجامعة'
          : sharedMotherName.trim(),
      title: 'الوالدة',
      gender: Gender.female,
      isDeceased: true,
      spouses: [
        SpouseInfo(id: h1Id, name: curFather),
        SpouseInfo(id: h2Id, name: cleanSiblingFather),
      ],
      sortOrder: 0,
    );

    final newSibling = FamilyMember(
      id: _generateId('m'),
      name: cleanSiblingName,
      gender: siblingGender,
      parentId: motherId,
      motherSpouseId: h2Id,
      paternalFatherName: cleanSiblingFather,
      isBranchAnchor: true,
      branchTitle: 'فرع $cleanSiblingName',
      sortOrder: 1,
    );

    final updatedMembers = document.members.map((m) {
      if (m.id == currentRoot.id) {
        return m.copyWith(
          parentId: motherId,
          motherSpouseId: h1Id,
          paternalFatherName: curFather,
          isBranchAnchor: true,
          branchTitle: m.branchTitle ?? 'فرع ${m.name}',
          sortOrder: 0,
        );
      }
      final hasExplicitCustom = m.isBranchAnchor &&
          ((m.branchTitle != null && m.branchTitle!.isNotEmpty) ||
              m.customColorValue != null);
      if (m.isBranchAnchor && !hasExplicitCustom) {
        return m.copyWith(isBranchAnchor: false);
      }
      return m;
    }).toList();

    _replaceActiveDocument(
      document.copyWith(
        rootId: motherId,
        members: [mother, ...updatedMembers, newSibling],
      ),
    );
    _selectedMemberId = newSibling.id;
    _focusedBranchAnchorId = null;
    _rebuildAll();
    notifyListeners();
    _persist();
    onRequestFocusNode?.call(newSibling.id);
    return newSibling;
  }

  void _replaceFamilyById(FamilyTreeDocument updated) {
    final idx = _families.indexWhere((f) => f.id == updated.id);
    if (idx >= 0) {
      _families[idx] = updated;
    }
  }

  /// Switches to [familyId] if needed and focuses [memberId] on the tree.
  void navigateToMemberInFamily(String familyId, String memberId) {
    if (_activeFamilyId != familyId) {
      selectFamily(familyId);
    }
    selectMember(memberId, focusCanvas: true);
  }

  /// Searches members across ALL saved families (optionally filtered to a single family),
  /// prioritizing [preferGender] and current-family or other-family results cleanly.
  List<CrossFamilyMemberRef> searchMembersAcrossAllFamilies(
    String query, {
    String? filterFamilyId,
    Gender? preferGender,
    String? excludeFamilyId,
    String? excludeMemberId,
  }) {
    final q = query.trim().toLowerCase();
    final results = <CrossFamilyMemberRef>[];

    for (final fam in _families) {
      if (filterFamilyId != null && fam.id != filterFamilyId) continue;
      final isCurrent = fam.id == document.id;
      final famIntel = isCurrent ? _intel : BranchIntelligence(document: fam);

      for (final m in fam.members) {
        if (excludeMemberId != null &&
            m.id == excludeMemberId &&
            (excludeFamilyId == null || fam.id == excludeFamilyId)) {
          continue;
        }
        final lineage = famIntel.metaById[m.id]?.fullPaternalLineage ?? m.name;
        if (q.isNotEmpty) {
          final matches = m.displayNameWithTitle.toLowerCase().contains(q) ||
              lineage.toLowerCase().contains(q) ||
              fam.familyName.toLowerCase().contains(q);
          if (!matches) continue;
        }
        results.add(
          CrossFamilyMemberRef(
            familyId: fam.id,
            familyName: fam.familyName,
            member: m,
            fullLineage: lineage,
            isCurrentFamily: isCurrent,
          ),
        );
      }
    }

    results.sort((a, b) {
      if (preferGender != null) {
        final ag = a.member.gender == preferGender ? 0 : 1;
        final bg = b.member.gender == preferGender ? 0 : 1;
        if (ag != bg) return ag.compareTo(bg);
      }
      final famCmp = a.familyName.compareTo(b.familyName);
      if (famCmp != 0) return famCmp;
      return a.member.name.compareTo(b.member.name);
    });
    return results;
  }

  /// Returns children residing in OTHER saved families where ([familyId], [memberId])
  /// is linked as their mother / second parent.
  List<CrossFamilyMemberRef> crossFamilyChildrenOf(
    String familyId,
    String memberId,
  ) {
    final results = <CrossFamilyMemberRef>[];
    for (final fam in _families) {
      if (fam.id == familyId) continue;
      final famIntel = BranchIntelligence(document: fam);
      for (final m in fam.members) {
        var matched =
            m.otherParentMemberId == memberId && m.otherParentFamilyId == familyId;
        if (!matched && m.parentId != null && m.motherSpouseId != null) {
          final p = famIntel.memberById[m.parentId!];
          if (p != null) {
            for (final sp in p.spouses) {
              if (sp.id == m.motherSpouseId &&
                  sp.linkedMemberId == memberId &&
                  sp.linkedFamilyId == familyId) {
                matched = true;
                break;
              }
            }
          }
        }
        if (matched) {
          results.add(
            CrossFamilyMemberRef(
              familyId: fam.id,
              familyName: fam.familyName,
              member: m,
              fullLineage: famIntel.metaById[m.id]?.fullPaternalLineage ?? m.name,
              isCurrentFamily: false,
            ),
          );
        }
      }
    }
    return results;
  }

  void updateMember(FamilyMember updated) {
    if (!hasActiveFamily) return;
    final activeFamId = document.id;
    final next = document.members.map((m) {
      if (m.id == updated.id) return updated;
      if (m.spouses.any((s) => !s.isCrossFamily && s.linkedMemberId == updated.id)) {
        return m.copyWith(
          spouses: m.spouses
              .map(
                (s) => (!s.isCrossFamily && s.linkedMemberId == updated.id)
                    ? s.copyWith(name: updated.displayNameWithTitle)
                    : s,
              )
              .toList(),
        );
      }
      return m;
    }).toList();
    _replaceActiveDocument(document.copyWith(members: next));

    // Also sync cached name for cross-family spouse links in other saved families
    for (var i = 0; i < _families.length; i++) {
      final fam = _families[i];
      if (fam.id == activeFamId) continue;
      var changed = false;
      final syncedMembers = fam.members.map((m) {
        if (m.spouses.any(
          (s) => s.linkedFamilyId == activeFamId && s.linkedMemberId == updated.id,
        )) {
          changed = true;
          return m.copyWith(
            spouses: m.spouses
                .map(
                  (s) => (s.linkedFamilyId == activeFamId &&
                          s.linkedMemberId == updated.id)
                      ? s.copyWith(name: updated.displayNameWithTitle)
                      : s,
                )
                .toList(),
          );
        }
        return m;
      }).toList();
      if (changed) {
        _families[i] = fam.copyWith(members: syncedMembers);
      }
    }

    _rebuildAll();
    notifyListeners();
    _persist();
  }

  /// Adds an external spouse (from outside all saved families).
  SpouseInfo? addSpouse({
    required String memberId,
    required String spouseName,
    String? notes,
  }) {
    final member = _intel.memberById[memberId];
    if (member == null || spouseName.trim().isEmpty) return null;
    final spouse = SpouseInfo(
      id: _generateId('sp'),
      name: spouseName.trim(),
      notes: _cleanOptional(notes),
    );
    updateMember(member.copyWith(spouses: [...member.spouses, spouse]));
    return spouse;
  }

  /// Links TWO existing members inside the SAME family tree as spouses (bi-directional).
  /// Returns null on success, or an Arabic validation error message.
  String? linkIntraFamilySpouses({
    required String memberAId,
    required String memberBId,
    String? notes,
  }) {
    final (_, err) = linkSpouseFromFamily(
      memberId: memberAId,
      targetFamilyId: document.id,
      targetMemberId: memberBId,
      notes: notes,
    );
    return err;
  }

  /// Links [memberId] (in the active family) with [targetMemberId] in ANY saved family
  /// ([targetFamilyId] can be the active family OR another saved family!), bi-directionally.
  /// Returns `(createdSpouseInfoOnActiveMember, errorMessage)`.
  (SpouseInfo?, String?) linkSpouseFromFamily({
    required String memberId,
    required String targetFamilyId,
    required String targetMemberId,
    String? notes,
  }) {
    if (!hasActiveFamily) return (null, 'لا توجد عائلة مفتوحة.');
    final activeFam = document;
    final memberA = _intel.memberById[memberId];
    if (memberA == null) return (null, 'تعذر العثور على الفرد في الشجرة.');

    final isSameFamily = targetFamilyId == activeFam.id;
    if (isSameFamily && memberId == targetMemberId) {
      return (null, 'لا يمكن ربط الفرد بنفسه.');
    }

    final targetFam = isSameFamily ? activeFam : familyById(targetFamilyId);
    if (targetFam == null) return (null, 'تعذر العثور على العائلة المختارة.');

    FamilyMember? memberB;
    for (final m in targetFam.members) {
      if (m.id == targetMemberId) {
        memberB = m;
        break;
      }
    }
    if (memberB == null) return (null, 'تعذر العثور على الزوج/ة في العائلة.');

    // Check if already linked — if so, return existing SpouseInfo cleanly
    for (final s in memberA.spouses) {
      final matchesTarget = isSameFamily
          ? (!s.isCrossFamily && s.linkedMemberId == targetMemberId)
          : (s.linkedFamilyId == targetFamilyId &&
              s.linkedMemberId == targetMemberId);
      if (matchesTarget) {
        return (s, 'الزوجان مرتبطان بالفعل.');
      }
    }

    final cleanNotes = _cleanOptional(notes);
    final spouseForA = SpouseInfo(
      id: _generateId('sp'),
      name: memberB.displayNameWithTitle,
      notes: cleanNotes,
      linkedMemberId: memberB.id,
      linkedFamilyId: isSameFamily ? null : targetFam.id,
      linkedFamilyName: isSameFamily ? null : targetFam.familyName,
    );
    final spouseForB = SpouseInfo(
      id: _generateId('sp'),
      name: memberA.displayNameWithTitle,
      notes: cleanNotes,
      linkedMemberId: memberA.id,
      linkedFamilyId: isSameFamily ? null : activeFam.id,
      linkedFamilyName: isSameFamily ? null : activeFam.familyName,
    );

    if (isSameFamily) {
      final next = activeFam.members.map((m) {
        if (m.id == memberA.id) {
          return m.copyWith(spouses: [...m.spouses, spouseForA]);
        }
        if (m.id == memberB!.id) {
          return m.copyWith(spouses: [...m.spouses, spouseForB]);
        }
        return m;
      }).toList();
      _replaceActiveDocument(activeFam.copyWith(members: next));
    } else {
      final nextA = activeFam.members
          .map(
            (m) => m.id == memberA.id
                ? m.copyWith(spouses: [...m.spouses, spouseForA])
                : m,
          )
          .toList();
      final nextB = targetFam.members
          .map(
            (m) => m.id == memberB!.id
                ? m.copyWith(spouses: [...m.spouses, spouseForB])
                : m,
          )
          .toList();
      _replaceActiveDocument(activeFam.copyWith(members: nextA));
      _replaceFamilyById(targetFam.copyWith(members: nextB));
    }

    _rebuildAll();
    notifyListeners();
    _persist();
    return (spouseForA, null);
  }

  /// Removes a spouse entry (and automatically unlinks the reciprocal link in either
  /// the same family OR another saved family, plus clears child motherSpouseId references).
  void removeSpouse({required String memberId, required String spouseId}) {
    final member = _intel.memberById[memberId];
    if (member == null) return;

    SpouseInfo? removed;
    for (final s in member.spouses) {
      if (s.id == spouseId) {
        removed = s;
        break;
      }
    }
    if (removed == null) return;
    final linkedOtherId = removed.linkedMemberId;
    final linkedOtherFamId = removed.linkedFamilyId;
    final activeFamId = document.id;

    final next = document.members.map((m) {
      var cur = m;
      if (cur.id == memberId) {
        cur = cur.copyWith(
          spouses: cur.spouses.where((s) => s.id != spouseId).toList(),
        );
      } else if (linkedOtherId != null &&
          linkedOtherFamId == null &&
          cur.id == linkedOtherId) {
        cur = cur.copyWith(
          spouses: cur.spouses
              .where((s) => s.isCrossFamily || s.linkedMemberId != memberId)
              .toList(),
        );
      }

      if (cur.parentId == memberId && cur.motherSpouseId == spouseId) {
        cur = cur.copyWith(
          motherSpouseId: null,
          otherParentMemberId: null,
          otherParentFamilyId: null,
        );
      }
      return cur;
    }).toList();

    _replaceActiveDocument(document.copyWith(members: next));

    // Also remove reciprocal link from the other saved family if cross-family
    if (linkedOtherId != null && linkedOtherFamId != null) {
      final otherFam = familyById(linkedOtherFamId);
      if (otherFam != null) {
        final removedReciprocalIds = <String>{};
        for (final m in otherFam.members) {
          if (m.id == linkedOtherId) {
            for (final s in m.spouses) {
              if (s.linkedFamilyId == activeFamId &&
                  s.linkedMemberId == memberId) {
                removedReciprocalIds.add(s.id);
              }
            }
          }
        }
        final nextOther = otherFam.members.map((m) {
          var cur = m;
          if (cur.id == linkedOtherId) {
            cur = cur.copyWith(
              spouses: cur.spouses
                  .where((s) => !removedReciprocalIds.contains(s.id))
                  .toList(),
            );
          }
          if (cur.parentId == linkedOtherId &&
              cur.motherSpouseId != null &&
              removedReciprocalIds.contains(cur.motherSpouseId)) {
            cur = cur.copyWith(
              motherSpouseId: null,
              otherParentMemberId: null,
              otherParentFamilyId: null,
            );
          }
          return cur;
        }).toList();
        _replaceFamilyById(otherFam.copyWith(members: nextOther));
      }
    }

    _rebuildAll();
    notifyListeners();
    _persist();
  }

  /// Assigns or changes the mother (spouse of parent) for an existing child.
  void assignChildMother({
    required String childId,
    String? motherSpouseId,
  }) {
    final child = _intel.memberById[childId];
    if (child == null) return;
    final cleanSpouseId = _cleanOptional(motherSpouseId);
    String? otherParentId;
    String? otherParentFamId;
    if (cleanSpouseId != null && child.parentId != null) {
      final parent = _intel.memberById[child.parentId!];
      if (parent != null) {
        for (final sp in parent.spouses) {
          if (sp.id == cleanSpouseId) {
            otherParentId = sp.linkedMemberId;
            otherParentFamId = sp.linkedFamilyId;
            break;
          }
        }
      }
    }
    updateMember(
      child.copyWith(
        motherSpouseId: cleanSpouseId,
        otherParentMemberId: otherParentId,
        otherParentFamilyId: otherParentFamId,
      ),
    );
  }

  /// Selects a mother for [childId] directly from ANY saved family!
  /// Automatically links her as a spouse of the child's parent (bi-directionally) if not already linked,
  /// then assigns her as the child's mother.
  String? assignChildMotherFromFamily({
    required String childId,
    required String motherFamilyId,
    required String motherMemberId,
  }) {
    final child = _intel.memberById[childId];
    if (child == null) return 'تعذر العثور على الابن في الشجرة.';
    final parentId = child.parentId;
    if (parentId == null) {
      // Root member: save as knownMotherName for smart maternal linking
      final fam = familyById(motherFamilyId);
      FamilyMember? mom;
      if (fam != null) {
        for (final m in fam.members) {
          if (m.id == motherMemberId) {
            mom = m;
            break;
          }
        }
      }
      if (mom == null) return 'تعذر العثور على الأم المختارة.';
      updateMember(
        child.copyWith(
          knownMotherName: mom.displayNameWithTitle,
          otherParentMemberId: mom.id,
          otherParentFamilyId:
              motherFamilyId == document.id ? null : motherFamilyId,
        ),
      );
      return null;
    }

    final (spouseInfo, err) = linkSpouseFromFamily(
      memberId: parentId,
      targetFamilyId: motherFamilyId,
      targetMemberId: motherMemberId,
    );
    if (spouseInfo == null) {
      return err ?? 'تعذر ربط الأم بالأب.';
    }
    assignChildMother(childId: childId, motherSpouseId: spouseInfo.id);
    return null;
  }

  void updateBranchCustomization({
    required String memberId,
    String? branchTitle,
    int? customColorValue,
    bool? isBranchAnchor,
  }) {
    final member = _intel.memberById[memberId];
    if (member == null) return;
    updateMember(
      member.copyWith(
        branchTitle: _cleanOptional(branchTitle),
        customColorValue: customColorValue,
        isBranchAnchor: isBranchAnchor ?? member.isBranchAnchor,
      ),
    );
  }

  bool deleteMemberSubtree(String memberId) {
    if (!hasActiveFamily || memberId == document.rootId) return false;
    final toRemove = _intel.getSubtreeMemberIds(memberId);
    final remaining =
        document.members.where((m) => !toRemove.contains(m.id)).toList();
    if (remaining.isEmpty) return false;

    _collapsedNodeIds.removeAll(toRemove);
    _replaceActiveDocument(document.copyWith(members: remaining));
    _rebuildAll();
    notifyListeners();
    _persist();
    return true;
  }

  // ---- Backup & Import ----

  String exportJsonPretty() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(document.toJson());
  }

  String exportAllFamiliesJsonPretty() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert({
      'version': 2,
      'exportedAt': DateTime.now().toIso8601String(),
      'families': _families.map((f) => f.toJson()).toList(),
    });
  }

  /// Imports a family JSON backup and adds it as a family in the workspace (non-destructive).
  String? importJson(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        return 'صيغة البيانات غير صالحة: يجب أن تكون بصيغة JSON صحيحة.';
      }
      final doc = FamilyTreeDocument.fromJson(decoded);
      if (doc.members.isEmpty) {
        return 'لا تحتوي البيانات على أي أفراد.';
      }
      final hasRoot = doc.members.any((m) => m.id == doc.rootId);
      final fixedDoc = doc.copyWith(
        id: _generateId('fam'),
        rootId: hasRoot ? doc.rootId : doc.members.first.id,
      );

      _families.insert(0, fixedDoc);
      _activeFamilyId = fixedDoc.id;
      _collapsedNodeIds.clear();
      _selectedMemberId = null;
      _focusedBranchAnchorId = null;
      _activeKinship = null;
      _rebuildAll();
      notifyListeners();
      _persist();
      return null;
    } catch (_) {
      return 'تعذر قراءة النسخة الاحتياطية: تأكد من لصق النص كاملاً.';
    }
  }

  String? _cleanOptional(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
