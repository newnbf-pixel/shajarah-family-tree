import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import '../models/family_models.dart';
import 'branch_intelligence.dart';

class PositionedNode {
  const PositionedNode({
    required this.memberId,
    required this.rect,
    required this.generation,
    required this.isCollapsed,
    required this.hiddenDescendantCount,
  });

  final String memberId;
  final Rect rect;
  final int generation;
  final bool isCollapsed;
  final int hiddenDescendantCount;

  Offset get center => rect.center;
}

class TreeEdge {
  const TreeEdge({
    required this.fromId,
    required this.toId,
    required this.start,
    required this.end,
    required this.color,
    required this.generation,
    required this.isHighlighted,
  });

  final String fromId;
  final String toId;
  final Offset start;
  final Offset end;
  final Color color;
  final int generation;
  final bool isHighlighted;
}

class GenerationBand {
  const GenerationBand({
    required this.generation,
    required this.startCoord,
    required this.extent,
    required this.label,
  });

  final int generation;

  /// Top Y in vertical mode, or Right X in horizontal RTL mode.
  final double startCoord;
  final double extent;
  final String label;
}

class TreeLayoutResult {
  const TreeLayoutResult({
    required this.canvasSize,
    required this.nodes,
    required this.edges,
    required this.generationBands,
    required this.isHorizontal,
  });

  final Size canvasSize;
  final Map<String, PositionedNode> nodes;
  final List<TreeEdge> edges;
  final List<GenerationBand> generationBands;
  final bool isHorizontal;
}

/// Pure-Dart tidy hierarchical tree layout engine supporting both:
/// - Vertical top-to-bottom pedigree (with Arabic RTL sibling ordering: eldest on right)
/// - Horizontal right-to-left pedigree (root on right, expanding generations leftward)
class TreeLayoutEngine {
  static const double cardWidth = 168.0;
  static const double cardHeight = 76.0;
  static const double horizontalSiblingGap = 24.0;
  static const double verticalLevelGap = 52.0;

  static const double horizontalCardWidth = 176.0;
  static const double horizontalCardHeight = 72.0;
  static const double horizontalLevelGap = 64.0;
  static const double verticalSiblingGap = 20.0;

  static const double canvasPadding = 112.0;

  static TreeLayoutResult compute({
    required BranchIntelligence intel,
    required Set<String> collapsedNodeIds,
    required BranchColorMode colorMode,
    required bool isDark,
    required bool isHorizontal,
    Set<String> highlightedEdgeNodeIds = const {},
    double scaleFactor = 1.0,
    Color? monochromeColor,
  }) {
    final rootId = intel.document.rootId;
    if (!intel.memberById.containsKey(rootId)) {
      return TreeLayoutResult(
        canvasSize: const Size(600, 600),
        nodes: const {},
        edges: const [],
        generationBands: const [],
        isHorizontal: isHorizontal,
      );
    }

    if (isHorizontal) {
      return _computeHorizontalRtl(
        intel: intel,
        rootId: rootId,
        collapsedNodeIds: collapsedNodeIds,
        colorMode: colorMode,
        isDark: isDark,
        highlightedEdgeNodeIds: highlightedEdgeNodeIds,
        scaleFactor: scaleFactor,
        monochromeColor: monochromeColor,
      );
    }

    return _computeVerticalRtl(
      intel: intel,
      rootId: rootId,
      collapsedNodeIds: collapsedNodeIds,
      colorMode: colorMode,
      isDark: isDark,
      highlightedEdgeNodeIds: highlightedEdgeNodeIds,
      scaleFactor: scaleFactor,
      monochromeColor: monochromeColor,
    );
  }

  /// Vertical layout: Root at top, generations descend downward.
  /// Siblings are placed Right-to-Left (first child on right) for natural Arabic reading flow.
  static TreeLayoutResult _computeVerticalRtl({
    required BranchIntelligence intel,
    required String rootId,
    required Set<String> collapsedNodeIds,
    required BranchColorMode colorMode,
    required bool isDark,
    required Set<String> highlightedEdgeNodeIds,
    required double scaleFactor,
    Color? monochromeColor,
  }) {
    final cw = cardWidth * scaleFactor;
    final ch = cardHeight * scaleFactor;
    final hGap = horizontalSiblingGap * scaleFactor;
    final vGap = verticalLevelGap * scaleFactor;

    final subtreeWidth = <String, double>{};
    final visitedMeasure = <String>{};

    List<FamilyMember> visibleChildren(String id) {
      if (collapsedNodeIds.contains(id)) return const [];
      return intel.childrenByParentId[id] ?? const [];
    }

    double measure(String id) {
      if (!visitedMeasure.add(id)) return cw;
      final kids = visibleChildren(id);
      if (kids.isEmpty) {
        subtreeWidth[id] = cw;
        return cw;
      }
      var total = 0.0;
      for (var i = 0; i < kids.length; i++) {
        total += measure(kids[i].id);
        if (i > 0) total += hGap;
      }
      final w = math.max(cw, total);
      subtreeWidth[id] = w;
      return w;
    }

    final totalTreeWidth = measure(rootId);
    final nodes = <String, PositionedNode>{};
    final edges = <TreeEdge>[];
    var maxGen = 1;
    final visitedPlace = <String>{};

    void place(String id, double leftX, int gen) {
      if (!visitedPlace.add(id)) return;
      if (gen > maxGen) maxGen = gen;

      final w = subtreeWidth[id] ?? cw;
      final nodeLeft = leftX + (w - cw) / 2;
      final nodeTop = canvasPadding + (gen - 1) * (ch + vGap);
      final rect = Rect.fromLTWH(nodeLeft, nodeTop, cw, ch);

      final isCollapsed = collapsedNodeIds.contains(id);
      final meta = intel.metaById[id];
      final hiddenCount = isCollapsed ? (meta?.totalDescendantsCount ?? 0) : 0;

      nodes[id] = PositionedNode(
        memberId: id,
        rect: rect,
        generation: gen,
        isCollapsed: isCollapsed,
        hiddenDescendantCount: hiddenCount,
      );

      final kids = visibleChildren(id);
      if (kids.isEmpty) return;

      // Arabic RTL ordering: reverse visual placement left-to-right so child 0 sits on the RIGHT.
      final rtlKids = kids.reversed.toList();
      var childrenTotalWidth = 0.0;
      for (var i = 0; i < rtlKids.length; i++) {
        childrenTotalWidth += subtreeWidth[rtlKids[i].id] ?? cw;
        if (i > 0) childrenTotalWidth += hGap;
      }

      var cursorX = leftX + (w - childrenTotalWidth) / 2;
      for (final kid in rtlKids) {
        final kw = subtreeWidth[kid.id] ?? cw;
        place(kid.id, cursorX, gen + 1);
        cursorX += kw + hGap;

        final childNode = nodes[kid.id];
        if (childNode != null) {
          final edgeColor = intel.resolveNodeColor(
            kid.id,
            colorMode,
            isDark: isDark,
            monochromeColor: monochromeColor,
          );
          final isHighlighted = highlightedEdgeNodeIds.contains(id) &&
              highlightedEdgeNodeIds.contains(kid.id);
          edges.add(
            TreeEdge(
              fromId: id,
              toId: kid.id,
              start: Offset(rect.center.dx, rect.bottom),
              end: Offset(childNode.rect.center.dx, childNode.rect.top),
              color: edgeColor,
              generation: gen + 1,
              isHighlighted: isHighlighted,
            ),
          );
        }
      }
    }

    place(rootId, canvasPadding, 1);

    final bands = <GenerationBand>[];
    for (var g = 1; g <= maxGen; g++) {
      final top = canvasPadding + (g - 1) * (ch + vGap) - 16;
      bands.add(
        GenerationBand(
          generation: g,
          startCoord: top,
          extent: ch + 32,
          label: generationArabicLabel(g),
        ),
      );
    }

    final canvasWidth = math.max(900.0, totalTreeWidth + canvasPadding * 2);
    final canvasHeight = math.max(
      700.0,
      canvasPadding * 2 + maxGen * ch + (maxGen - 1) * vGap,
    );

    return TreeLayoutResult(
      canvasSize: Size(canvasWidth, canvasHeight),
      nodes: nodes,
      edges: edges,
      generationBands: bands,
      isHorizontal: false,
    );
  }

  /// Horizontal RTL layout: Root sits on the RIGHT edge and generations expand LEFTWARD.
  static TreeLayoutResult _computeHorizontalRtl({
    required BranchIntelligence intel,
    required String rootId,
    required Set<String> collapsedNodeIds,
    required BranchColorMode colorMode,
    required bool isDark,
    required Set<String> highlightedEdgeNodeIds,
    required double scaleFactor,
    Color? monochromeColor,
  }) {
    final cw = horizontalCardWidth * scaleFactor;
    final ch = horizontalCardHeight * scaleFactor;
    final lGap = horizontalLevelGap * scaleFactor;
    final sGap = verticalSiblingGap * scaleFactor;

    final subtreeHeight = <String, double>{};
    final visitedMeasure = <String>{};
    var maxGen = 1;

    List<FamilyMember> visibleChildren(String id) {
      if (collapsedNodeIds.contains(id)) return const [];
      return intel.childrenByParentId[id] ?? const [];
    }

    double measure(String id, int gen) {
      if (!visitedMeasure.add(id)) return ch;
      if (gen > maxGen) maxGen = gen;
      final kids = visibleChildren(id);
      if (kids.isEmpty) {
        subtreeHeight[id] = ch;
        return ch;
      }
      var total = 0.0;
      for (var i = 0; i < kids.length; i++) {
        total += measure(kids[i].id, gen + 1);
        if (i > 0) total += sGap;
      }
      final h = math.max(ch, total);
      subtreeHeight[id] = h;
      return h;
    }

    final totalTreeHeight = measure(rootId, 1);
    final totalTreeWidth = maxGen * cw + (maxGen - 1) * lGap;
    final canvasWidth = math.max(900.0, totalTreeWidth + canvasPadding * 2);
    final canvasHeight = math.max(700.0, totalTreeHeight + canvasPadding * 2);

    final nodes = <String, PositionedNode>{};
    final edges = <TreeEdge>[];
    final visitedPlace = <String>{};

    void place(String id, double topY, int gen) {
      if (!visitedPlace.add(id)) return;
      final h = subtreeHeight[id] ?? ch;
      final nodeTop = topY + (h - ch) / 2;
      // Right-to-left: gen 1 on the far right, deeper generations move left.
      final nodeLeft = canvasWidth - canvasPadding - gen * cw - (gen - 1) * lGap;
      final rect = Rect.fromLTWH(nodeLeft, nodeTop, cw, ch);

      final isCollapsed = collapsedNodeIds.contains(id);
      final meta = intel.metaById[id];
      final hiddenCount = isCollapsed ? (meta?.totalDescendantsCount ?? 0) : 0;

      nodes[id] = PositionedNode(
        memberId: id,
        rect: rect,
        generation: gen,
        isCollapsed: isCollapsed,
        hiddenDescendantCount: hiddenCount,
      );

      final kids = visibleChildren(id);
      if (kids.isEmpty) return;

      var childrenTotalHeight = 0.0;
      for (var i = 0; i < kids.length; i++) {
        childrenTotalHeight += subtreeHeight[kids[i].id] ?? ch;
        if (i > 0) childrenTotalHeight += sGap;
      }

      var cursorY = topY + (h - childrenTotalHeight) / 2;
      for (final kid in kids) {
        final kh = subtreeHeight[kid.id] ?? ch;
        place(kid.id, cursorY, gen + 1);
        cursorY += kh + sGap;

        final childNode = nodes[kid.id];
        if (childNode != null) {
          final edgeColor = intel.resolveNodeColor(
            kid.id,
            colorMode,
            isDark: isDark,
            monochromeColor: monochromeColor,
          );
          final isHighlighted = highlightedEdgeNodeIds.contains(id) &&
              highlightedEdgeNodeIds.contains(kid.id);
          edges.add(
            TreeEdge(
              fromId: id,
              toId: kid.id,
              start: Offset(rect.left, rect.center.dy),
              end: Offset(childNode.rect.right, childNode.rect.center.dy),
              color: edgeColor,
              generation: gen + 1,
              isHighlighted: isHighlighted,
            ),
          );
        }
      }
    }

    place(rootId, canvasPadding, 1);

    final bands = <GenerationBand>[];
    for (var g = 1; g <= maxGen; g++) {
      final left = canvasWidth - canvasPadding - g * cw - (g - 1) * lGap - 16;
      bands.add(
        GenerationBand(
          generation: g,
          startCoord: left,
          extent: cw + 32,
          label: generationArabicLabel(g),
        ),
      );
    }

    return TreeLayoutResult(
      canvasSize: Size(canvasWidth, canvasHeight),
      nodes: nodes,
      edges: edges,
      generationBands: bands,
      isHorizontal: true,
    );
  }

  static String generationArabicLabel(int generation) {
    switch (generation) {
      case 1:
        return 'الجيل الأول • الجد المؤسس';
      case 2:
        return 'الجيل الثاني • الفروع الرئيسية';
      case 3:
        return 'الجيل الثالث • الأحفاد';
      case 4:
        return 'الجيل الرابع • أبناء الأحفاد';
      case 5:
        return 'الجيل الخامس';
      case 6:
        return 'الجيل السادس';
      default:
        return 'الجيل $generation';
    }
  }
}
