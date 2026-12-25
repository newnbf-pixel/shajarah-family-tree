import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/branch_intelligence.dart';
import '../models/family_models.dart';
import 'sample_family_data.dart';

class FamilyTreeController extends ChangeNotifier {
  static const String _storageKey = 'shajarah_tree_document_v1';
  static const String _darkModeKey = 'shajarah_dark_mode_v1';

  FamilyTreeDocument _document = buildSampleFamilyTree();
  late BranchIntelligence _intel = BranchIntelligence(document: _document);

  BranchColorMode _colorMode = BranchColorMode.byBranch;
  TreeViewMode _viewMode = TreeViewMode.verticalTree;
  bool _isDarkMode = false;
  bool _isInitialized = false;

  final Set<String> _collapsedNodeIds = {};
  String? _selectedMemberId;
  String? _focusedBranchAnchorId;
  KinshipResult? _activeKinship;

  /// One-shot callback hook used by the canvas to smoothly center/zoom on a node.
  void Function(String memberId)? onRequestFocusNode;
  void Function()? onRequestFitAll;

  FamilyTreeDocument get document => _document;
  BranchIntelligence get intel => _intel;
  BranchColorMode get colorMode => _colorMode;
  TreeViewMode get viewMode => _viewMode;
  bool get isDarkMode => _isDarkMode;
  bool get isInitialized => _isInitialized;

  Set<String> get collapsedNodeIds => Set.unmodifiable(_collapsedNodeIds);
  String? get selectedMemberId => _selectedMemberId;
  String? get focusedBranchAnchorId => _focusedBranchAnchorId;
  KinshipResult? get activeKinship => _activeKinship;

  /// IDs that should be visually highlighted (either active kinship path or selected member's lineage).
  Set<String> get highlightedPathIds {
    if (_activeKinship != null) {
      return _activeKinship!.pathMemberIds.toSet();
    }
    if (_selectedMemberId != null) {
      return _intel.metaById[_selectedMemberId!]?.ancestorIds.toSet() ?? const {};
    }
    return const {};
  }

  /// IDs that belong to the currently focused branch (or empty if no branch filter is active).
  Set<String> get focusedBranchMemberIds {
    if (_focusedBranchAnchorId == null) return const {};
    final subtree = _intel.getSubtreeMemberIds(_focusedBranchAnchorId!);
    final anchorMeta = _intel.metaById[_focusedBranchAnchorId!];
    if (anchorMeta != null) {
      subtree.addAll(anchorMeta.ancestorIds);
    }
    return subtree;
  }

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isDarkMode = prefs.getBool(_darkModeKey) ?? false;
      final savedJson = prefs.getString(_storageKey);
      if (savedJson != null && savedJson.trim().isNotEmpty) {
        final decoded = jsonDecode(savedJson);
        if (decoded is Map<String, dynamic>) {
          final loaded = FamilyTreeDocument.fromJson(decoded);
          if (loaded.members.isNotEmpty) {
            _document = loaded;
          }
        }
      }
    } catch (_) {
      // Fallback safely to sample data if storage is unreadable.
    }
    _rebuildIntel();
    _isInitialized = true;
    notifyListeners();
  }

  void _rebuildIntel() {
    _intel = BranchIntelligence(document: _document);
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

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(_document.toJson()));
      await prefs.setBool(_darkModeKey, _isDarkMode);
    } catch (_) {
      // Ignore persistence errors in tests or restricted environments.
    }
  }

  String _generateId(String prefix) {
    final ts = DateTime.now().microsecondsSinceEpoch;
    final rand = math.Random().nextInt(9999);
    return '${prefix}_${ts}_$rand';
  }

  // ---- View & Display Controls ----

  void setColorMode(BranchColorMode mode) {
    if (_colorMode == mode) return;
    _colorMode = mode;
    notifyListeners();
  }

  void setViewMode(TreeViewMode mode) {
    if (_viewMode == mode) return;
    _viewMode = mode;
    notifyListeners();
  }

  void toggleDarkMode() {
    _isDarkMode = !_isDarkMode;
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

  /// Collapses every member at or deeper than [maxVisibleGeneration] who has children.
  void collapseToGeneration(int maxVisibleGeneration) {
    _collapsedNodeIds.clear();
    for (final m in _document.members) {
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

  /// Ensures all ancestors of [memberId] are expanded so it is visible on canvas.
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

  // ---- CRUD Operations ----

  void updateFamilyMeta({required String familyName, String? subtitle}) {
    _document = _document.copyWith(
      familyName: familyName.trim().isEmpty ? 'شجرة العائلة' : familyName.trim(),
      subtitle: subtitle?.trim(),
    );
    _rebuildIntel();
    notifyListeners();
    _persist();
  }

  FamilyMember addChild({
    required String parentId,
    required String name,
    required Gender gender,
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
    final isPrimaryBranch = parentId == _document.rootId;

    final newMember = FamilyMember(
      id: _generateId('m'),
      name: name.trim(),
      gender: gender,
      parentId: parentId,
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

    _document = _document.copyWith(
      members: [..._document.members, newMember],
    );
    _collapsedNodeIds.remove(parentId);
    _selectedMemberId = newMember.id;
    _rebuildIntel();
    notifyListeners();
    _persist();
    onRequestFocusNode?.call(newMember.id);
    return newMember;
  }

  /// Upward Expansion: Adds a new older ancestor ABOVE the current root!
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
    final oldRootId = _document.rootId;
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

    final updatedMembers = _document.members.map((m) {
      if (m.id == oldRootId) {
        return m.copyWith(
          parentId: newRoot.id,
          isBranchAnchor: true,
          branchTitle: m.branchTitle ?? 'فرع ${m.name}',
        );
      }
      return m;
    }).toList();

    _document = _document.copyWith(
      rootId: newRoot.id,
      members: [newRoot, ...updatedMembers],
    );
    _selectedMemberId = newRoot.id;
    _focusedBranchAnchorId = null;
    _rebuildIntel();
    notifyListeners();
    _persist();
    onRequestFocusNode?.call(newRoot.id);
    return newRoot;
  }

  void updateMember(FamilyMember updated) {
    final next = _document.members.map((m) {
      if (m.id == updated.id) return updated;
      return m;
    }).toList();
    _document = _document.copyWith(members: next);
    _rebuildIntel();
    notifyListeners();
    _persist();
  }

  void addSpouse({
    required String memberId,
    required String spouseName,
    String? notes,
  }) {
    final member = _intel.memberById[memberId];
    if (member == null || spouseName.trim().isEmpty) return;
    final spouse = SpouseInfo(
      id: _generateId('sp'),
      name: spouseName.trim(),
      notes: _cleanOptional(notes),
    );
    updateMember(member.copyWith(spouses: [...member.spouses, spouse]));
  }

  void removeSpouse({required String memberId, required String spouseId}) {
    final member = _intel.memberById[memberId];
    if (member == null) return;
    updateMember(
      member.copyWith(
        spouses: member.spouses.where((s) => s.id != spouseId).toList(),
      ),
    );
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

  /// Deletes [memberId] and its entire subtree. Cannot delete the sole root ancestor.
  bool deleteMemberSubtree(String memberId) {
    if (memberId == _document.rootId) return false;
    final toRemove = _intel.getSubtreeMemberIds(memberId);
    final remaining =
        _document.members.where((m) => !toRemove.contains(m.id)).toList();
    if (remaining.isEmpty) return false;

    _collapsedNodeIds.removeAll(toRemove);
    _document = _document.copyWith(members: remaining);
    _rebuildIntel();
    notifyListeners();
    _persist();
    return true;
  }

  // ---- Tree Reset, Backup & Restore ----

  void startFreshTree({
    required String familyName,
    required String rootName,
    String? rootTitle,
    Gender rootGender = Gender.male,
    int? rootBirthYear,
    bool rootIsDeceased = false,
  }) {
    final rootId = _generateId('m');
    _document = FamilyTreeDocument(
      familyName: familyName.trim().isEmpty ? 'شجرة العائلة' : familyName.trim(),
      subtitle: 'شجرة عائلية خاصة',
      rootId: rootId,
      members: [
        FamilyMember(
          id: rootId,
          name: rootName.trim().isEmpty ? 'الجد المؤسس' : rootName.trim(),
          title: _cleanOptional(rootTitle),
          gender: rootGender,
          birthYear: rootBirthYear,
          isDeceased: rootIsDeceased,
        ),
      ],
    );
    _collapsedNodeIds.clear();
    _selectedMemberId = rootId;
    _focusedBranchAnchorId = null;
    _activeKinship = null;
    _rebuildIntel();
    notifyListeners();
    _persist();
    onRequestFitAll?.call();
  }

  void loadSampleTree() {
    _document = buildSampleFamilyTree();
    _collapsedNodeIds.clear();
    _selectedMemberId = null;
    _focusedBranchAnchorId = null;
    _activeKinship = null;
    _rebuildIntel();
    notifyListeners();
    _persist();
    onRequestFitAll?.call();
  }

  String exportJsonPretty() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(_document.toJson());
  }

  /// Imports a family tree JSON string. Returns null on success, or an Arabic error message.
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
      final fixedDoc = hasRoot
          ? doc
          : doc.copyWith(rootId: doc.members.first.id);

      _document = fixedDoc;
      _collapsedNodeIds.clear();
      _selectedMemberId = null;
      _focusedBranchAnchorId = null;
      _activeKinship = null;
      _rebuildIntel();
      notifyListeners();
      _persist();
      onRequestFitAll?.call();
      return null;
    } catch (e) {
      return 'تعذر قراءة ملف النسخة الاحتياطية: تأكد من نسخ النص كاملاً.';
    }
  }

  String? _cleanOptional(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
