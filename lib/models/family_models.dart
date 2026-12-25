import 'package:material_ui/material_ui.dart';

enum Gender {
  male,
  female;

  String get arabicLabel => this == Gender.male ? 'ذكر' : 'أنثى';
  String get childLabel => this == Gender.male ? 'ابن' : 'ابنة';
  String get deceasedHonorific =>
      this == Gender.male ? 'رحمه الله' : 'رحمها الله';

  static Gender fromString(String? value) {
    return value == 'female' ? Gender.female : Gender.male;
  }
}

/// Visual branch distinction modes switchable in real time.
enum BranchColorMode {
  byBranch,
  byGeneration,
  byGender,
  monochrome;

  String get arabicLabel {
    switch (this) {
      case BranchColorMode.byBranch:
        return 'حسب الفروع';
      case BranchColorMode.byGeneration:
        return 'حسب الأجيال';
      case BranchColorMode.byGender:
        return 'حسب النوع';
      case BranchColorMode.monochrome:
        return 'لون موحّد';
    }
  }

  IconData get icon {
    switch (this) {
      case BranchColorMode.byBranch:
        return Icons.account_tree_outlined;
      case BranchColorMode.byGeneration:
        return Icons.layers_outlined;
      case BranchColorMode.byGender:
        return Icons.people_outline_rounded;
      case BranchColorMode.monochrome:
        return Icons.contrast_rounded;
    }
  }

  static BranchColorMode fromString(String? value) {
    for (final v in values) {
      if (v.name == value) return v;
    }
    return BranchColorMode.byBranch;
  }
}

/// App light/dark/system theme preference.
enum AppThemePreference {
  system,
  light,
  dark;

  String get arabicLabel {
    switch (this) {
      case AppThemePreference.system:
        return 'حسب النظام';
      case AppThemePreference.light:
        return 'نهاري';
      case AppThemePreference.dark:
        return 'ليلي';
    }
  }

  ThemeMode get themeMode {
    switch (this) {
      case AppThemePreference.system:
        return ThemeMode.system;
      case AppThemePreference.light:
        return ThemeMode.light;
      case AppThemePreference.dark:
        return ThemeMode.dark;
    }
  }

  static AppThemePreference fromString(String? value) {
    for (final v in values) {
      if (v.name == value) return v;
    }
    return AppThemePreference.light;
  }
}

/// Curated architectural accent color palettes selectable by the user in Settings.
enum AppAccentPreset {
  forest,
  navy,
  cedar,
  slate,
  burgundy,
  olive;

  String get arabicLabel {
    switch (this) {
      case AppAccentPreset.forest:
        return 'أخضر تراثي';
      case AppAccentPreset.navy:
        return 'أزرق كحلي';
      case AppAccentPreset.cedar:
        return 'بني خشبي';
      case AppAccentPreset.slate:
        return 'رمادي معماري';
      case AppAccentPreset.burgundy:
        return 'عنابي هادئ';
      case AppAccentPreset.olive:
        return 'زيتوني طبيعي';
    }
  }

  Color get lightPrimary {
    switch (this) {
      case AppAccentPreset.forest:
        return const Color(0xFF1B4332);
      case AppAccentPreset.navy:
        return const Color(0xFF1E3A5F);
      case AppAccentPreset.cedar:
        return const Color(0xFF5C3D2E);
      case AppAccentPreset.slate:
        return const Color(0xFF2D3748);
      case AppAccentPreset.burgundy:
        return const Color(0xFF6B2D3E);
      case AppAccentPreset.olive:
        return const Color(0xFF3F5E38);
    }
  }

  Color get darkPrimary {
    switch (this) {
      case AppAccentPreset.forest:
        return const Color(0xFF52B788);
      case AppAccentPreset.navy:
        return const Color(0xFF63B3ED);
      case AppAccentPreset.cedar:
        return const Color(0xFFD4A373);
      case AppAccentPreset.slate:
        return const Color(0xFFA0AEC0);
      case AppAccentPreset.burgundy:
        return const Color(0xFFD67D92);
      case AppAccentPreset.olive:
        return const Color(0xFF8AB17D);
    }
  }

  static AppAccentPreset fromString(String? value) {
    for (final v in values) {
      if (v.name == value) return v;
    }
    return AppAccentPreset.forest;
  }
}

/// Visual card/text sizing preference for tree & directory views.
enum DisplayDensity {
  compact,
  balanced,
  spacious;

  String get arabicLabel {
    switch (this) {
      case DisplayDensity.compact:
        return 'صغير';
      case DisplayDensity.balanced:
        return 'متوسط';
      case DisplayDensity.spacious:
        return 'كبير';
    }
  }

  double get scaleFactor {
    switch (this) {
      case DisplayDensity.compact:
        return 0.88;
      case DisplayDensity.balanced:
        return 1.0;
      case DisplayDensity.spacious:
        return 1.14;
    }
  }

  static DisplayDensity fromString(String? value) {
    for (final v in values) {
      if (v.name == value) return v;
    }
    return DisplayDensity.balanced;
  }
}

/// Full user-configurable application settings covering Display, Colors, Notifications, and PDF defaults.
class AppSettings {
  const AppSettings({
    this.showVisualTree = true,
    this.displayDensity = DisplayDensity.balanced,
    this.showLineageCodes = true,
    this.showMotherAndSpouseInfo = true,
    this.showMarriageArcs = true,
    this.showBranchFilterBar = true,
    this.showLifespanYears = true,
    this.includePdfVisualTree = true,
    this.themePreference = AppThemePreference.light,
    this.accentPreset = AppAccentPreset.forest,
    this.colorMode = BranchColorMode.byBranch,
    this.notifyRootMatches = true,
    this.notifyMotherMatches = true,
    this.notifyCrossMatches = true,
    this.notifyBackupReminder = true,
    this.showActionToasts = true,
    this.hapticFeedback = true,
  });

  // Display controls
  final bool showVisualTree;
  final DisplayDensity displayDensity;
  final bool showLineageCodes;
  final bool showMotherAndSpouseInfo;
  final bool showMarriageArcs;
  final bool showBranchFilterBar;
  final bool showLifespanYears;
  final bool includePdfVisualTree;

  // Color & Theme controls
  final AppThemePreference themePreference;
  final AppAccentPreset accentPreset;
  final BranchColorMode colorMode;

  // Notification & Feedback controls
  final bool notifyRootMatches;
  final bool notifyMotherMatches;
  final bool notifyCrossMatches;
  final bool notifyBackupReminder;
  final bool showActionToasts;
  final bool hapticFeedback;

  AppSettings copyWith({
    bool? showVisualTree,
    DisplayDensity? displayDensity,
    bool? showLineageCodes,
    bool? showMotherAndSpouseInfo,
    bool? showMarriageArcs,
    bool? showBranchFilterBar,
    bool? showLifespanYears,
    bool? includePdfVisualTree,
    AppThemePreference? themePreference,
    AppAccentPreset? accentPreset,
    BranchColorMode? colorMode,
    bool? notifyRootMatches,
    bool? notifyMotherMatches,
    bool? notifyCrossMatches,
    bool? notifyBackupReminder,
    bool? showActionToasts,
    bool? hapticFeedback,
  }) {
    return AppSettings(
      showVisualTree: showVisualTree ?? this.showVisualTree,
      displayDensity: displayDensity ?? this.displayDensity,
      showLineageCodes: showLineageCodes ?? this.showLineageCodes,
      showMotherAndSpouseInfo:
          showMotherAndSpouseInfo ?? this.showMotherAndSpouseInfo,
      showMarriageArcs: showMarriageArcs ?? this.showMarriageArcs,
      showBranchFilterBar: showBranchFilterBar ?? this.showBranchFilterBar,
      showLifespanYears: showLifespanYears ?? this.showLifespanYears,
      includePdfVisualTree: includePdfVisualTree ?? this.includePdfVisualTree,
      themePreference: themePreference ?? this.themePreference,
      accentPreset: accentPreset ?? this.accentPreset,
      colorMode: colorMode ?? this.colorMode,
      notifyRootMatches: notifyRootMatches ?? this.notifyRootMatches,
      notifyMotherMatches: notifyMotherMatches ?? this.notifyMotherMatches,
      notifyCrossMatches: notifyCrossMatches ?? this.notifyCrossMatches,
      notifyBackupReminder: notifyBackupReminder ?? this.notifyBackupReminder,
      showActionToasts: showActionToasts ?? this.showActionToasts,
      hapticFeedback: hapticFeedback ?? this.hapticFeedback,
    );
  }

  Map<String, dynamic> toJson() => {
        'showVisualTree': showVisualTree,
        'displayDensity': displayDensity.name,
        'showLineageCodes': showLineageCodes,
        'showMotherAndSpouseInfo': showMotherAndSpouseInfo,
        'showMarriageArcs': showMarriageArcs,
        'showBranchFilterBar': showBranchFilterBar,
        'showLifespanYears': showLifespanYears,
        'includePdfVisualTree': includePdfVisualTree,
        'themePreference': themePreference.name,
        'accentPreset': accentPreset.name,
        'colorMode': colorMode.name,
        'notifyRootMatches': notifyRootMatches,
        'notifyMotherMatches': notifyMotherMatches,
        'notifyCrossMatches': notifyCrossMatches,
        'notifyBackupReminder': notifyBackupReminder,
        'showActionToasts': showActionToasts,
        'hapticFeedback': hapticFeedback,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      showVisualTree: json['showVisualTree'] != false,
      displayDensity:
          DisplayDensity.fromString(json['displayDensity']?.toString()),
      showLineageCodes: json['showLineageCodes'] != false,
      showMotherAndSpouseInfo: json['showMotherAndSpouseInfo'] != false,
      showMarriageArcs: json['showMarriageArcs'] != false,
      showBranchFilterBar: json['showBranchFilterBar'] != false,
      showLifespanYears: json['showLifespanYears'] != false,
      includePdfVisualTree: json['includePdfVisualTree'] != false,
      themePreference:
          AppThemePreference.fromString(json['themePreference']?.toString()),
      accentPreset: AppAccentPreset.fromString(json['accentPreset']?.toString()),
      colorMode: BranchColorMode.fromString(json['colorMode']?.toString()),
      notifyRootMatches: json['notifyRootMatches'] != false,
      notifyMotherMatches: json['notifyMotherMatches'] != false,
      notifyCrossMatches: json['notifyCrossMatches'] != false,
      notifyBackupReminder: json['notifyBackupReminder'] != false,
      showActionToasts: json['showActionToasts'] != false,
      hapticFeedback: json['hapticFeedback'] != false,
    );
  }
}

/// Tree visualization modes.
enum TreeViewMode {
  verticalTree,
  horizontalTree,
  outlineList;

  String get arabicLabel {
    switch (this) {
      case TreeViewMode.verticalTree:
        return 'شجري عمودي';
      case TreeViewMode.horizontalTree:
        return 'شجري أفقي';
      case TreeViewMode.outlineList:
        return 'دليل هرمي';
    }
  }

  IconData get icon {
    switch (this) {
      case TreeViewMode.verticalTree:
        return Icons.schema_rounded;
      case TreeViewMode.horizontalTree:
        return Icons.align_horizontal_right_rounded;
      case TreeViewMode.outlineList:
        return Icons.format_list_bulleted_rounded;
    }
  }
}

class SpouseInfo {
  const SpouseInfo({
    required this.id,
    required this.name,
    this.notes,
    this.linkedMemberId,
    this.linkedFamilyId,
    this.linkedFamilyName,
  });

  final String id;
  final String name;
  final String? notes;

  /// If non-null, this spouse is an existing member in this family (when [linkedFamilyId] is null)
  /// OR in another saved family identified by [linkedFamilyId].
  final String? linkedMemberId;

  /// Family ID of the spouse when linked across two different saved families.
  final String? linkedFamilyId;

  /// Cached family name of the cross-family spouse for clear badges & PDF reports.
  final String? linkedFamilyName;

  bool get isLinkedToMember =>
      linkedMemberId != null && linkedMemberId!.isNotEmpty;

  bool get isCrossFamily =>
      isLinkedToMember &&
      linkedFamilyId != null &&
      linkedFamilyId!.isNotEmpty;

  /// True when linked inside the SAME family tree (no separate [linkedFamilyId]).
  bool get isFromSameFamily => isLinkedToMember && !isCrossFamily;

  SpouseInfo copyWith({
    String? id,
    String? name,
    Object? notes = _sentinel,
    Object? linkedMemberId = _sentinel,
    Object? linkedFamilyId = _sentinel,
    Object? linkedFamilyName = _sentinel,
  }) {
    return SpouseInfo(
      id: id ?? this.id,
      name: name ?? this.name,
      notes: notes == _sentinel ? this.notes : notes as String?,
      linkedMemberId: linkedMemberId == _sentinel
          ? this.linkedMemberId
          : linkedMemberId as String?,
      linkedFamilyId: linkedFamilyId == _sentinel
          ? this.linkedFamilyId
          : linkedFamilyId as String?,
      linkedFamilyName: linkedFamilyName == _sentinel
          ? this.linkedFamilyName
          : linkedFamilyName as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (notes != null && notes!.isNotEmpty) 'notes': notes,
        if (linkedMemberId != null && linkedMemberId!.isNotEmpty)
          'linkedMemberId': linkedMemberId,
        if (linkedFamilyId != null && linkedFamilyId!.isNotEmpty)
          'linkedFamilyId': linkedFamilyId,
        if (linkedFamilyName != null && linkedFamilyName!.isNotEmpty)
          'linkedFamilyName': linkedFamilyName,
      };

  factory SpouseInfo.fromJson(Map<String, dynamic> json) {
    return SpouseInfo(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      notes: json['notes']?.toString(),
      linkedMemberId: json['linkedMemberId']?.toString(),
      linkedFamilyId: json['linkedFamilyId']?.toString(),
      linkedFamilyName: json['linkedFamilyName']?.toString(),
    );
  }
}

class FamilyMember {
  const FamilyMember({
    required this.id,
    required this.name,
    required this.gender,
    this.parentId,
    this.motherSpouseId,
    this.otherParentMemberId,
    this.otherParentFamilyId,
    this.paternalFatherName,
    this.knownMotherName,
    this.title,
    this.birthYear,
    this.deathYear,
    this.isDeceased = false,
    this.city,
    this.phone,
    this.notes,
    this.spouses = const [],
    this.isBranchAnchor = false,
    this.branchTitle,
    this.customColorValue,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final Gender gender;
  final String? parentId;

  /// References the specific [SpouseInfo.id] on the parent's [spouses] list
  /// identifying this child's mother (when parent is male) or father (when parent is a shared mother).
  final String? motherSpouseId;

  /// Optional direct [FamilyMember.id] of the mother (or second parent) when linked to a tree member.
  final String? otherParentMemberId;

  /// Optional family ID of the mother (or second parent) when linked to a member in ANOTHER saved family.
  final String? otherParentFamilyId;

  /// Paternal father's name when this founder/member is linked under a Shared Mother (إخوة لأم),
  /// preserving authentic paternal lineage (e.g. "خالد بن سعد") rather than maternal attribution.
  final String? paternalFatherName;

  /// Optional mother name recorded on a standalone root founder so the app can auto-detect
  /// when 2+ separate families share the same mother (أخوان لأم).
  final String? knownMotherName;

  /// Optional honorific or Kunya (e.g., "الشيخ", "د.", "أبو محمد").
  final String? title;
  final int? birthYear;
  final int? deathYear;
  final bool isDeceased;
  final String? city;
  final String? phone;
  final String? notes;
  final List<SpouseInfo> spouses;

  /// When true (automatically true for Generation 2 primary branches, or manually
  /// toggled on a deeper sub-branch), this node anchors a distinct named/colored branch.
  final bool isBranchAnchor;

  /// Custom branch/clan title (e.g., "فرع آل عبدالله" or "فخذ الصالح").
  final String? branchTitle;

  /// Optional ARGB color int overriding the auto-assigned branch color.
  final int? customColorValue;

  /// Controls sibling ordering in the tree.
  final int sortOrder;

  String get displayNameWithTitle {
    if (title != null && title!.trim().isNotEmpty) {
      return '${title!.trim()} $name';
    }
    return name;
  }

  String get lifespanText {
    if (birthYear == null && deathYear == null) {
      return isDeceased ? gender.deceasedHonorific : '';
    }
    if (birthYear != null && (isDeceased || deathYear != null)) {
      return deathYear != null
          ? '$birthYear - $deathYear'
          : '$birthYear - ${gender.deceasedHonorific}';
    }
    if (birthYear != null) {
      return 'مواليد $birthYear';
    }
    return 'توفي $deathYear';
  }

  FamilyMember copyWith({
    String? id,
    String? name,
    Gender? gender,
    Object? parentId = _sentinel,
    Object? motherSpouseId = _sentinel,
    Object? otherParentMemberId = _sentinel,
    Object? otherParentFamilyId = _sentinel,
    Object? paternalFatherName = _sentinel,
    Object? knownMotherName = _sentinel,
    Object? title = _sentinel,
    Object? birthYear = _sentinel,
    Object? deathYear = _sentinel,
    bool? isDeceased,
    Object? city = _sentinel,
    Object? phone = _sentinel,
    Object? notes = _sentinel,
    List<SpouseInfo>? spouses,
    bool? isBranchAnchor,
    Object? branchTitle = _sentinel,
    Object? customColorValue = _sentinel,
    int? sortOrder,
  }) {
    return FamilyMember(
      id: id ?? this.id,
      name: name ?? this.name,
      gender: gender ?? this.gender,
      parentId: parentId == _sentinel ? this.parentId : parentId as String?,
      motherSpouseId: motherSpouseId == _sentinel
          ? this.motherSpouseId
          : motherSpouseId as String?,
      otherParentMemberId: otherParentMemberId == _sentinel
          ? this.otherParentMemberId
          : otherParentMemberId as String?,
      otherParentFamilyId: otherParentFamilyId == _sentinel
          ? this.otherParentFamilyId
          : otherParentFamilyId as String?,
      paternalFatherName: paternalFatherName == _sentinel
          ? this.paternalFatherName
          : paternalFatherName as String?,
      knownMotherName: knownMotherName == _sentinel
          ? this.knownMotherName
          : knownMotherName as String?,
      title: title == _sentinel ? this.title : title as String?,
      birthYear: birthYear == _sentinel ? this.birthYear : birthYear as int?,
      deathYear: deathYear == _sentinel ? this.deathYear : deathYear as int?,
      isDeceased: isDeceased ?? this.isDeceased,
      city: city == _sentinel ? this.city : city as String?,
      phone: phone == _sentinel ? this.phone : phone as String?,
      notes: notes == _sentinel ? this.notes : notes as String?,
      spouses: spouses ?? this.spouses,
      isBranchAnchor: isBranchAnchor ?? this.isBranchAnchor,
      branchTitle:
          branchTitle == _sentinel ? this.branchTitle : branchTitle as String?,
      customColorValue: customColorValue == _sentinel
          ? this.customColorValue
          : customColorValue as int?,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'gender': gender.name,
        'parentId': parentId,
        if (motherSpouseId != null && motherSpouseId!.isNotEmpty)
          'motherSpouseId': motherSpouseId,
        if (otherParentMemberId != null && otherParentMemberId!.isNotEmpty)
          'otherParentMemberId': otherParentMemberId,
        if (otherParentFamilyId != null && otherParentFamilyId!.isNotEmpty)
          'otherParentFamilyId': otherParentFamilyId,
        if (paternalFatherName != null && paternalFatherName!.isNotEmpty)
          'paternalFatherName': paternalFatherName,
        if (knownMotherName != null && knownMotherName!.isNotEmpty)
          'knownMotherName': knownMotherName,
        if (title != null && title!.isNotEmpty) 'title': title,
        if (birthYear != null) 'birthYear': birthYear,
        if (deathYear != null) 'deathYear': deathYear,
        'isDeceased': isDeceased,
        if (city != null && city!.isNotEmpty) 'city': city,
        if (phone != null && phone!.isNotEmpty) 'phone': phone,
        if (notes != null && notes!.isNotEmpty) 'notes': notes,
        if (spouses.isNotEmpty)
          'spouses': spouses.map((s) => s.toJson()).toList(),
        'isBranchAnchor': isBranchAnchor,
        if (branchTitle != null && branchTitle!.isNotEmpty)
          'branchTitle': branchTitle,
        if (customColorValue != null) 'customColorValue': customColorValue,
        'sortOrder': sortOrder,
      };

  factory FamilyMember.fromJson(Map<String, dynamic> json) {
    final rawSpouses = json['spouses'] as List<dynamic>? ?? const [];
    return FamilyMember(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      gender: Gender.fromString(json['gender']?.toString()),
      parentId: json['parentId']?.toString(),
      motherSpouseId: json['motherSpouseId']?.toString(),
      otherParentMemberId: json['otherParentMemberId']?.toString(),
      otherParentFamilyId: json['otherParentFamilyId']?.toString(),
      paternalFatherName: json['paternalFatherName']?.toString(),
      knownMotherName: json['knownMotherName']?.toString(),
      title: json['title']?.toString(),
      birthYear: (json['birthYear'] as num?)?.toInt(),
      deathYear: (json['deathYear'] as num?)?.toInt(),
      isDeceased: json['isDeceased'] == true,
      city: json['city']?.toString(),
      phone: json['phone']?.toString(),
      notes: json['notes']?.toString(),
      spouses: rawSpouses
          .whereType<Map<String, dynamic>>()
          .map(SpouseInfo.fromJson)
          .toList(),
      isBranchAnchor: json['isBranchAnchor'] == true,
      branchTitle: json['branchTitle']?.toString(),
      customColorValue: (json['customColorValue'] as num?)?.toInt(),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }
}

const Object _sentinel = Object();

class FamilyTreeDocument {
  const FamilyTreeDocument({
    this.id = 'fam_default',
    required this.familyName,
    required this.rootId,
    required this.members,
    this.subtitle,
    this.linkedSourceNames = const [],
  });

  final String id;
  final String familyName;
  final String? subtitle;
  final String rootId;
  final List<FamilyMember> members;
  final List<String> linkedSourceNames;

  FamilyMember? get rootMember {
    if (members.isEmpty) return null;
    for (final m in members) {
      if (m.id == rootId) return m;
    }
    return members.first;
  }

  /// Exact count of members strictly tracing back to [rootId] (the founding root and descendants).
  /// Excludes external spouses and any unattached nodes.
  int get rootLineageCount {
    if (members.isEmpty) return 0;
    final byId = <String, FamilyMember>{for (final m in members) m.id: m};
    final effectiveRootId =
        byId.containsKey(rootId) ? rootId : members.first.id;
    final childrenByParent = <String, List<String>>{};
    for (final m in members) {
      if (m.parentId != null && byId.containsKey(m.parentId)) {
        childrenByParent.putIfAbsent(m.parentId!, () => []).add(m.id);
      }
    }
    final visited = <String>{};
    final stack = <String>[effectiveRootId];
    while (stack.isNotEmpty) {
      final cur = stack.removeLast();
      if (!visited.add(cur)) continue;
      final kids = childrenByParent[cur];
      if (kids != null) stack.addAll(kids);
    }
    return visited.length;
  }

  FamilyTreeDocument copyWith({
    String? id,
    String? familyName,
    Object? subtitle = _sentinel,
    String? rootId,
    List<FamilyMember>? members,
    List<String>? linkedSourceNames,
  }) {
    return FamilyTreeDocument(
      id: id ?? this.id,
      familyName: familyName ?? this.familyName,
      subtitle: subtitle == _sentinel ? this.subtitle : subtitle as String?,
      rootId: rootId ?? this.rootId,
      members: members ?? this.members,
      linkedSourceNames: linkedSourceNames ?? this.linkedSourceNames,
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': 2,
        'id': id,
        'familyName': familyName,
        if (subtitle != null && subtitle!.isNotEmpty) 'subtitle': subtitle,
        'rootId': rootId,
        'members': members.map((m) => m.toJson()).toList(),
        if (linkedSourceNames.isNotEmpty)
          'linkedSourceNames': linkedSourceNames,
      };

  factory FamilyTreeDocument.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'] as List<dynamic>? ?? const [];
    final rawLinked = json['linkedSourceNames'] as List<dynamic>? ?? const [];
    return FamilyTreeDocument(
      id: json['id']?.toString() ??
          'fam_${DateTime.now().microsecondsSinceEpoch}',
      familyName: json['familyName']?.toString() ?? 'شجرة العائلة',
      subtitle: json['subtitle']?.toString(),
      rootId: json['rootId']?.toString() ?? '',
      members: rawMembers
          .whereType<Map<String, dynamic>>()
          .map(FamilyMember.fromJson)
          .toList(),
      linkedSourceNames: rawLinked.map((e) => e.toString()).toList(),
    );
  }
}

/// Computed logical metadata for every member in the family tree.
class MemberComputedMeta {
  const MemberComputedMeta({
    required this.memberId,
    required this.generation,
    required this.lineageCode,
    required this.primaryBranchId,
    required this.activeBranchId,
    required this.activeBranchName,
    required this.branchBaseColor,
    required this.depthInsideBranch,
    required this.directChildrenCount,
    required this.totalDescendantsCount,
    required this.ancestorIds,
    required this.fullPaternalLineage,
    this.motherName,
    this.motherLinkedMemberId,
    this.motherLinkedFamilyId,
    this.motherLinkedFamilyName,
    this.motherBadgeColor,
    this.parentHasMultipleSpouses = false,
    this.parentIsFemale = false,
    this.isMaternalHalfBranch = false,
  });

  final String memberId;

  /// 1-indexed generation (Root = 1, Children = 2, Grandchildren = 3...).
  final int generation;

  /// Logical hierarchical code (e.g. "1", "1.2", "1.2.1").
  final String lineageCode;

  /// ID of the Generation-2 Primary Branch (null for root).
  final String? primaryBranchId;

  /// ID of the nearest Branch Anchor (either Gen-2 Primary Branch, or a promoted Sub-Branch Anchor).
  final String? activeBranchId;

  /// Human-readable branch name (e.g. "فرع عبدالله" or custom branch title).
  final String activeBranchName;

  /// Base color of the active branch.
  final Color branchBaseColor;

  /// Number of generations below the active branch anchor (used for tonal shading).
  final int depthInsideBranch;

  final int directChildrenCount;
  final int totalDescendantsCount;

  /// Ordered from root down to this member (inclusive).
  final List<String> ancestorIds;

  /// Arabic lineage string (e.g. "محمد بن خالد بن عبدالله بن منصور").
  final String fullPaternalLineage;

  /// Resolved display name of the second parent: mother (when tree parent is father) OR father (when tree parent is a shared mother).
  final String? motherName;

  /// Member ID of the second parent if linked to a member in this or another family.
  final String? motherLinkedMemberId;

  /// Family ID of the second parent if linked from ANOTHER saved family.
  final String? motherLinkedFamilyId;

  /// Family name of the second parent if linked from ANOTHER saved family.
  final String? motherLinkedFamilyName;

  /// Distinct visual badge color for this second parent among multiple spouses.
  final Color? motherBadgeColor;

  /// True when this member's tree parent has 2 or more spouses.
  final bool parentHasMultipleSpouses;

  /// True when this member's direct tree parent is female (e.g. Shared Mother uniting maternal half-siblings).
  final bool parentIsFemale;

  /// True when this member belongs to a maternal half-sibling branch (إخوة لأم) under a Shared Mother.
  final bool isMaternalHalfBranch;

  /// Crisp Arabic prefix for the second parent badge: "الأب" when parent is a shared mother, "الأم" when parent is a father.
  String get secondParentPrefix => parentIsFemale ? 'الأب' : 'الأم';
}

/// Reference to a member located in any saved family (used for cross-family spouse/mother picking & children lookup).
class CrossFamilyMemberRef {
  const CrossFamilyMemberRef({
    required this.familyId,
    required this.familyName,
    required this.member,
    required this.fullLineage,
    required this.isCurrentFamily,
  });

  final String familyId;
  final String familyName;
  final FamilyMember member;
  final String fullLineage;
  final bool isCurrentFamily;
}

/// Represents a verified marriage link between two existing members of the same family tree.
class IntraFamilyMarriage {
  const IntraFamilyMarriage({
    required this.memberAId,
    required this.memberBId,
    this.notes,
  });

  final String memberAId;
  final String memberBId;
  final String? notes;
}

/// Summary of a primary or promoted family branch for the Smart Branch Bar & Branch Manager.
class BranchSummary {
  const BranchSummary({
    required this.anchorId,
    required this.title,
    required this.anchorName,
    required this.lineageCode,
    required this.color,
    required this.memberCount,
    required this.livingCount,
    required this.maxDepth,
    required this.isSubBranch,
  });

  final String anchorId;
  final String title;
  final String anchorName;
  final String lineageCode;
  final Color color;
  final int memberCount;
  final int livingCount;
  final int maxDepth;
  final bool isSubBranch;
}

/// Result of computing kinship between two members.
class KinshipResult {
  const KinshipResult({
    required this.fromId,
    required this.toId,
    required this.lowestCommonAncestorId,
    required this.relationshipTitle,
    required this.detailedExplanation,
    required this.pathMemberIds,
    required this.upSteps,
    required this.downSteps,
  });

  final String fromId;
  final String toId;
  final String lowestCommonAncestorId;
  final String relationshipTitle;
  final String detailedExplanation;
  final List<String> pathMemberIds;
  final int upSteps;
  final int downSteps;
}

/// Group of 2+ family members sharing the same/similar normalized Arabic name.
class SimilarNameGroup {
  const SimilarNameGroup({
    required this.normalizedKey,
    required this.displayName,
    required this.members,
  });

  final String normalizedKey;
  final String displayName;
  final List<FamilyMember> members;

  int get count => members.length;
}

/// Identifies a grandchild along with their parent and paternal/maternal grandparents.
class GrandchildRecord {
  const GrandchildRecord({
    required this.grandchild,
    required this.parent,
    this.paternalGrandparent,
    this.maternalGrandparent,
    this.maternalGrandparentFamilyName,
  });

  final FamilyMember grandchild;
  final FamilyMember parent;
  final FamilyMember? paternalGrandparent;
  final FamilyMember? maternalGrandparent;
  final String? maternalGrandparentFamilyName;
}

/// Summary of grandchildren grouped under a specific grandparent in the family tree.
class GrandparentSummary {
  const GrandparentSummary({
    required this.grandparent,
    required this.directGrandchildren,
    required this.maleGrandchildrenCount,
    required this.femaleGrandchildrenCount,
  });

  final FamilyMember grandparent;
  final List<GrandchildRecord> directGrandchildren;
  final int maleGrandchildrenCount;
  final int femaleGrandchildrenCount;

  int get totalGrandchildren => directGrandchildren.length;
}

/// Sons vs daughters breakdown for a specific generation.
class GenerationGenderStats {
  const GenerationGenderStats({
    required this.generation,
    required this.sonsCount,
    required this.daughtersCount,
  });

  final int generation;
  final int sonsCount;
  final int daughtersCount;

  int get total => sonsCount + daughtersCount;
}

/// Sons vs daughters breakdown for a specific parent.
class ParentChildrenStats {
  const ParentChildrenStats({
    required this.parent,
    required this.sonsCount,
    required this.daughtersCount,
  });

  final FamilyMember parent;
  final int sonsCount;
  final int daughtersCount;

  int get total => sonsCount + daughtersCount;
}

/// Detailed record for a marriage between two members from the SAME family.
class IntraFamilyMarriageRecord {
  const IntraFamilyMarriageRecord({
    required this.memberA,
    required this.memberB,
    this.kinshipTitle,
    required this.sonsCount,
    required this.daughtersCount,
    this.notes,
  });

  final FamilyMember memberA;
  final FamilyMember memberB;
  final String? kinshipTitle;
  final int sonsCount;
  final int daughtersCount;
  final String? notes;

  int get childrenCount => sonsCount + daughtersCount;
}

class TreeStatistics {
  const TreeStatistics({
    required this.totalMembers,
    required this.maleCount,
    required this.femaleCount,
    required this.livingCount,
    required this.deceasedCount,
    required this.totalGenerations,
    required this.totalBranches,
    required this.membersByGeneration,
    required this.largestBranchName,
    required this.largestBranchCount,
    this.sonsCount = 0,
    this.daughtersCount = 0,
    this.genderByGeneration = const [],
    this.childrenByParent = const [],
    this.similarNameGroups = const [],
    this.grandchildRecords = const [],
    this.grandparentSummaries = const [],
    this.intraFamilyMarriageRecords = const [],
    this.externalMarriagesCount = 0,
  });

  final int totalMembers;
  final int maleCount;
  final int femaleCount;
  final int livingCount;
  final int deceasedCount;
  final int totalGenerations;
  final int totalBranches;
  final Map<int, int> membersByGeneration;
  final String? largestBranchName;
  final int largestBranchCount;

  // Sons & daughters analytics (children with a parent in the tree)
  final int sonsCount;
  final int daughtersCount;
  final List<GenerationGenderStats> genderByGeneration;
  final List<ParentChildrenStats> childrenByParent;

  // Repeated / similar names analytics
  final List<SimilarNameGroup> similarNameGroups;

  // Grandchildren & their grandparents analytics
  final List<GrandchildRecord> grandchildRecords;
  final List<GrandparentSummary> grandparentSummaries;

  // Intra-family marriages analytics
  final List<IntraFamilyMarriageRecord> intraFamilyMarriageRecords;
  final int externalMarriagesCount;

  int get totalRepeatedNameMembers =>
      similarNameGroups.fold<int>(0, (sum, g) => sum + g.count);

  int get totalGrandchildren => grandchildRecords.length;

  int get intraFamilyMarriagesCount => intraFamilyMarriageRecords.length;

  /// Distinct root-lineage males involved in intra-family marriages.
  int get intraFamilyHusbandsCount {
    final ids = <String>{};
    for (final rec in intraFamilyMarriageRecords) {
      if (rec.memberA.gender == Gender.male) ids.add(rec.memberA.id);
      if (rec.memberB.gender == Gender.male) ids.add(rec.memberB.id);
    }
    return ids.length;
  }

  /// Distinct root-lineage females involved in intra-family marriages.
  int get intraFamilyWivesCount {
    final ids = <String>{};
    for (final rec in intraFamilyMarriageRecords) {
      if (rec.memberA.gender == Gender.female) ids.add(rec.memberA.id);
      if (rec.memberB.gender == Gender.female) ids.add(rec.memberB.id);
    }
    return ids.length;
  }

  /// Total distinct root-lineage individuals involved in intra-family marriages.
  int get intraFamilyUniqueMembersCount =>
      intraFamilyHusbandsCount + intraFamilyWivesCount;

  /// Total sons (males) born to intra-family married couples.
  int get intraFamilySonsCount =>
      intraFamilyMarriageRecords.fold<int>(0, (sum, r) => sum + r.sonsCount);

  /// Total daughters (females) born to intra-family married couples.
  int get intraFamilyDaughtersCount =>
      intraFamilyMarriageRecords.fold<int>(0, (sum, r) => sum + r.daughtersCount);
}
