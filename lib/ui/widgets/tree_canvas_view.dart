import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/tree_layout_engine.dart';
import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';
import 'member_node_card.dart';

class TreeCanvasView extends StatefulWidget {
  const TreeCanvasView({
    super.key,
    required this.controller,
    required this.onOpenMemberDetails,
    required this.onQuickAddChild,
  });

  final FamilyTreeController controller;
  final ValueChanged<String> onOpenMemberDetails;
  final ValueChanged<String> onQuickAddChild;

  @override
  State<TreeCanvasView> createState() => _TreeCanvasViewState();
}

class _TreeCanvasViewState extends State<TreeCanvasView>
    with SingleTickerProviderStateMixin {
  final TransformationController _transformController =
      TransformationController();
  late final AnimationController _animController;
  Animation<Matrix4>? _matrixAnimation;

  Size _viewportSize = Size.zero;
  TreeLayoutResult? _lastLayout;
  bool _hasInitialFit = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addListener(() {
        if (_matrixAnimation != null) {
          _transformController.value = _matrixAnimation!.value;
        }
      });

    widget.controller.onRequestFocusNode = _focusOnNode;
    widget.controller.onRequestFitAll = _fitToScreen;
  }

  @override
  void didUpdateWidget(covariant TreeCanvasView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      widget.controller.onRequestFocusNode = _focusOnNode;
      widget.controller.onRequestFitAll = _fitToScreen;
    }
  }

  @override
  void dispose() {
    if (widget.controller.onRequestFocusNode == _focusOnNode) {
      widget.controller.onRequestFocusNode = null;
    }
    if (widget.controller.onRequestFitAll == _fitToScreen) {
      widget.controller.onRequestFitAll = null;
    }
    _animController.dispose();
    _transformController.dispose();
    super.dispose();
  }

  void _animateToMatrix(Matrix4 target) {
    _animController.stop();
    _matrixAnimation = Matrix4Tween(
      begin: _transformController.value,
      end: target,
    ).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward(from: 0);
  }

  void _fitToScreen({bool animate = true}) {
    final layout = _lastLayout;
    if (layout == null || _viewportSize.isEmpty || layout.nodes.isEmpty) return;

    // Compute tight bounds of actual nodes.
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

    const pad = 48.0;
    final contentW = (maxX - minX) + pad * 2;
    final contentH = (maxY - minY) + pad * 2;
    final scaleX = _viewportSize.width / contentW;
    final scaleY = _viewportSize.height / contentH;
    final scale = math.min(scaleX, scaleY).clamp(0.22, 1.05);

    final contentCenterX = (minX + maxX) / 2;
    final contentCenterY = (minY + maxY) / 2;

    final tx = _viewportSize.width / 2 - contentCenterX * scale;
    final ty = _viewportSize.height / 2 - contentCenterY * scale;

    final matrix = Matrix4.identity()
      ..setEntry(0, 3, tx)
      ..setEntry(1, 3, ty)
      ..setEntry(0, 0, scale)
      ..setEntry(1, 1, scale);

    if (animate) {
      _animateToMatrix(matrix);
    } else {
      _transformController.value = matrix;
    }
  }

  void _focusOnNode(String memberId) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final layout = _lastLayout;
      if (layout == null || _viewportSize.isEmpty) return;
      final pos = layout.nodes[memberId];
      if (pos == null) return;

      const targetScale = 0.95;
      final tx = _viewportSize.width / 2 - pos.center.dx * targetScale;
      final ty = _viewportSize.height / 2 - pos.center.dy * targetScale;

      final matrix = Matrix4.identity()
        ..setEntry(0, 3, tx)
        ..setEntry(1, 3, ty)
        ..setEntry(0, 0, targetScale)
        ..setEntry(1, 1, targetScale);
      _animateToMatrix(matrix);
    });
  }

  void _zoomBy(double factor) {
    if (_viewportSize.isEmpty) return;
    final current = _transformController.value;
    final currentScale = current.getMaxScaleOnAxis();
    final nextScale = (currentScale * factor).clamp(0.18, 2.2);
    final actualFactor = nextScale / currentScale;

    final focalX = _viewportSize.width / 2;
    final focalY = _viewportSize.height / 2;

    final tx = focalX - (focalX - current.getTranslation().x) * actualFactor;
    final ty = focalY - (focalY - current.getTranslation().y) * actualFactor;

    final next = Matrix4.identity()
      ..setEntry(0, 3, tx)
      ..setEntry(1, 3, ty)
      ..setEntry(0, 0, nextScale)
      ..setEntry(1, 1, nextScale);

    _animateToMatrix(next);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isHorizontal = ctrl.viewMode == TreeViewMode.horizontalTree;
    final highlightedIds = ctrl.highlightedPathIds;
    final focusedBranchIds = ctrl.focusedBranchMemberIds;

    final layout = TreeLayoutEngine.compute(
      intel: ctrl.intel,
      collapsedNodeIds: ctrl.collapsedNodeIds,
      colorMode: ctrl.colorMode,
      isDark: isDark,
      isHorizontal: isHorizontal,
      highlightedEdgeNodeIds: highlightedIds,
    );
    _lastLayout = layout;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        if (_viewportSize != size) {
          _viewportSize = size;
          if (!_hasInitialFit && size.width > 0 && size.height > 0) {
            _hasInitialFit = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _fitToScreen(animate: false);
            });
          }
        }

        return Stack(
          children: [
            // Interactive Infinite Tree Canvas
            InteractiveViewer(
              transformationController: _transformController,
              constrained: false,
              boundaryMargin: const EdgeInsets.all(600),
              minScale: 0.16,
              maxScale: 2.4,
              child: SizedBox(
                width: layout.canvasSize.width,
                height: layout.canvasSize.height,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Grid, Generation Bands & Bezier Branch Connectors
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _TreeCanvasPainter(
                          layout: layout,
                          isDark: isDark,
                          showGenerationBands:
                              ctrl.colorMode == BranchColorMode.byGeneration,
                          focusedBranchIds: focusedBranchIds,
                        ),
                      ),
                    ),

                    // Positioned Member Cards
                    for (final entry in layout.nodes.entries)
                      _buildPositionedCard(
                        entry.value,
                        ctrl,
                        isDark,
                        highlightedIds,
                        focusedBranchIds,
                        isHorizontal,
                      ),
                  ],
                ),
              ),
            ),

            // Active Kinship Path Banner
            if (ctrl.activeKinship != null)
              Positioned(
                top: 10,
                left: 12,
                right: 12,
                child: _ActiveBannerCard(
                  icon: Icons.hub_rounded,
                  accentColor: const Color(0xFFD49A2A),
                  title: 'صلة القرابة: ${ctrl.activeKinship!.relationshipTitle}',
                  subtitle: ctrl.activeKinship!.detailedExplanation,
                  onClose: ctrl.clearKinshipComparison,
                ),
              ),

            // Floating Canvas Zoom & Layout Controls (bottom-left in RTL)
            Positioned(
              left: 14,
              bottom: 18,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _CanvasActionButton(
                    icon: Icons.add_rounded,
                    tooltip: 'تكبير',
                    onTap: () => _zoomBy(1.25),
                  ),
                  const SizedBox(height: 8),
                  _CanvasActionButton(
                    icon: Icons.remove_rounded,
                    tooltip: 'تصغير',
                    onTap: () => _zoomBy(0.8),
                  ),
                  const SizedBox(height: 8),
                  _CanvasActionButton(
                    icon: Icons.fit_screen_rounded,
                    tooltip: 'ملاءمة الشاشة',
                    onTap: () => _fitToScreen(animate: true),
                  ),
                  const SizedBox(height: 8),
                  _CanvasActionButton(
                    icon: ctrl.collapsedNodeIds.isEmpty
                        ? Icons.compress_rounded
                        : Icons.expand_rounded,
                    tooltip: ctrl.collapsedNodeIds.isEmpty
                        ? 'طيّ الفروع للجيل الثاني'
                        : 'توسيع كل الفروع',
                    onTap: () {
                      if (ctrl.collapsedNodeIds.isEmpty) {
                        ctrl.collapseToGeneration(2);
                      } else {
                        ctrl.expandAll();
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) _fitToScreen(animate: true);
                        });
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPositionedCard(
    PositionedNode pos,
    FamilyTreeController ctrl,
    bool isDark,
    Set<String> highlightedIds,
    Set<String> focusedBranchIds,
    bool isHorizontal,
  ) {
    final member = ctrl.intel.memberById[pos.memberId];
    final meta = ctrl.intel.metaById[pos.memberId];
    if (member == null || meta == null) return const SizedBox.shrink();

    final color = ctrl.intel.resolveNodeColor(
      pos.memberId,
      ctrl.colorMode,
      isDark: isDark,
    );
    final isSelected = ctrl.selectedMemberId == pos.memberId;
    final isHighlighted = highlightedIds.contains(pos.memberId);
    final isDimmed = focusedBranchIds.isNotEmpty &&
        !focusedBranchIds.contains(pos.memberId);

    return Positioned(
      left: pos.rect.left,
      top: pos.rect.top,
      width: pos.rect.width,
      height: pos.rect.height,
      child: MemberNodeCard(
        member: member,
        meta: meta,
        accentColor: color,
        isSelected: isSelected,
        isHighlighted: isHighlighted,
        isDimmed: isDimmed,
        isCollapsed: pos.isCollapsed,
        isHorizontal: isHorizontal,
        onTap: () {
          ctrl.selectMember(pos.memberId);
          widget.onOpenMemberDetails(pos.memberId);
        },
        onQuickAddChild: () => widget.onQuickAddChild(pos.memberId),
        onToggleCollapse: () => ctrl.toggleCollapse(pos.memberId),
      ),
    );
  }
}

class _TreeCanvasPainter extends CustomPainter {
  const _TreeCanvasPainter({
    required this.layout,
    required this.isDark,
    required this.showGenerationBands,
    required this.focusedBranchIds,
  });

  final TreeLayoutResult layout;
  final bool isDark;
  final bool showGenerationBands;
  final Set<String> focusedBranchIds;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Subtle architectural dot grid
    final dotPaint = Paint()
      ..color = (isDark ? Colors.white : const Color(0xFF132A2E))
          .withValues(alpha: isDark ? 0.06 : 0.07)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6;

    const spacing = 36.0;
    for (double x = spacing; x < size.width; x += spacing) {
      for (double y = spacing; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
      }
    }

    // 2. Generation bands (especially prominent in "By Generation" mode)
    if (showGenerationBands) {
      for (final band in layout.generationBands) {
        final isEven = band.generation.isEven;
        final bandPaint = Paint()
          ..color = (isDark ? Colors.white : const Color(0xFF132A2E))
              .withValues(alpha: isEven ? 0.035 : 0.015);

        if (!layout.isHorizontal) {
          final rect = Rect.fromLTWH(24, band.startCoord, size.width - 48, band.extent);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(14)),
            bandPaint,
          );
          _drawBandLabel(canvas, band.label, Offset(size.width - 40, band.startCoord + 8));
        } else {
          final rect = Rect.fromLTWH(band.startCoord, 24, band.extent, size.height - 48);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(14)),
            bandPaint,
          );
          _drawBandLabel(canvas, band.label, Offset(band.startCoord + band.extent - 10, 32));
        }
      }
    }

    // 3. Draw normal edges first, then highlighted edges on top for crisp layering
    final normalEdges = <TreeEdge>[];
    final highlightedEdges = <TreeEdge>[];
    for (final e in layout.edges) {
      if (e.isHighlighted) {
        highlightedEdges.add(e);
      } else {
        normalEdges.add(e);
      }
    }

    for (final e in normalEdges) {
      _drawEdge(canvas, e, highlighted: false);
    }
    for (final e in highlightedEdges) {
      _drawEdge(canvas, e, highlighted: true);
    }
  }

  void _drawBandLabel(Canvas canvas, String text, Offset topRight) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: (isDark ? Colors.white : const Color(0xFF132A2E))
              .withValues(alpha: 0.45),
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, Offset(topRight.dx - tp.width, topRight.dy));
  }

  void _drawEdge(Canvas canvas, TreeEdge edge, {required bool highlighted}) {
    final isDimmed = focusedBranchIds.isNotEmpty &&
        !(focusedBranchIds.contains(edge.fromId) &&
            focusedBranchIds.contains(edge.toId));

    final path = Path()..moveTo(edge.start.dx, edge.start.dy);
    if (!layout.isHorizontal) {
      final midY = (edge.start.dy + edge.end.dy) / 2;
      path.cubicTo(
        edge.start.dx,
        midY,
        edge.end.dx,
        midY,
        edge.end.dx,
        edge.end.dy,
      );
    } else {
      final midX = (edge.start.dx + edge.end.dx) / 2;
      path.cubicTo(
        midX,
        edge.start.dy,
        midX,
        edge.end.dy,
        edge.end.dx,
        edge.end.dy,
      );
    }

    // Logical tapering: trunk branches are thicker, deeper twigs are refined.
    final baseStroke = (3.4 - (edge.generation - 2) * 0.35).clamp(1.6, 3.4);

    if (highlighted) {
      final glowPaint = Paint()
        ..color = const Color(0xFFD49A2A).withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = baseStroke + 5.0
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(path, glowPaint);
    }

    final strokePaint = Paint()
      ..color = highlighted
          ? const Color(0xFFD49A2A)
          : edge.color.withValues(
              alpha: isDimmed ? 0.14 : (isDark ? 0.85 : 0.78),
            )
      ..style = PaintingStyle.stroke
      ..strokeWidth = highlighted ? baseStroke + 1.2 : baseStroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, strokePaint);

    // Small connection terminal dot at child entry
    final dotPaint = Paint()
      ..color = strokePaint.color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(edge.end, highlighted ? 4.0 : 3.0, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _TreeCanvasPainter oldDelegate) {
    return oldDelegate.layout != layout ||
        oldDelegate.isDark != isDark ||
        oldDelegate.showGenerationBands != showGenerationBands ||
        oldDelegate.focusedBranchIds != focusedBranchIds;
  }
}

class _CanvasActionButton extends StatelessWidget {
  const _CanvasActionButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: isDark ? const Color(0xFF1D2E34) : Colors.white,
        elevation: 3,
        shadowColor: Colors.black26,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(
              icon,
              size: 21,
              color: isDark ? Colors.white : const Color(0xFF132A2E),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveBannerCard extends StatelessWidget {
  const _ActiveBannerCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.onClose,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(14),
      color: isDark ? const Color(0xFF1D2E34) : Colors.white,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accentColor, width: 1.4),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: accentColor, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 18),
              onPressed: onClose,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}
