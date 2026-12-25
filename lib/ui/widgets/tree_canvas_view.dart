import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/tree_layout_engine.dart';
import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';
import '../../theme/app_theme.dart';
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
  String? _lastFramedFamilyId;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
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

  /// Smart initial framing: keeps cards crisp & readable (0.85x-1.0x) centered on the Root
  /// instead of shrinking large trees into tiny unreadable dots!
  void _frameRootComfortably({bool animate = false}) {
    final layout = _lastLayout;
    if (layout == null || _viewportSize.isEmpty || layout.nodes.isEmpty) return;

    final rootPos = layout.nodes[widget.controller.document.rootId] ??
        layout.nodes.values.first;

    // If tree is small (<= 6 nodes), fit comfortably up to 1.0x; otherwise focus root cleanly at 0.92x.
    if (layout.nodes.length <= 6) {
      _fitToScreen(animate: animate, maxScale: 1.0);
      return;
    }

    const scale = 0.92;
    final tx = _viewportSize.width / 2 - rootPos.center.dx * scale;
    final ty = (layout.isHorizontal ? _viewportSize.height / 2 : 110.0) -
        rootPos.center.dy * scale;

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

  void _fitToScreen({bool animate = true, double maxScale = 1.05}) {
    final layout = _lastLayout;
    if (layout == null || _viewportSize.isEmpty || layout.nodes.isEmpty) return;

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

    const pad = 44.0;
    final contentW = (maxX - minX) + pad * 2;
    final contentH = (maxY - minY) + pad * 2;
    final scaleX = _viewportSize.width / contentW;
    final scaleY = _viewportSize.height / contentH;
    final scale = math.min(scaleX, scaleY).clamp(0.24, maxScale);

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

      const targetScale = 0.96;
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
    final nextScale = (currentScale * factor).clamp(0.2, 2.2);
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
        final needsInitialFrame = _viewportSize != size ||
            _lastFramedFamilyId != ctrl.document.id;
        if (needsInitialFrame && size.width > 0 && size.height > 0) {
          _viewportSize = size;
          _lastFramedFamilyId = ctrl.document.id;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _frameRootComfortably(animate: false);
          });
        }

        return Stack(
          children: [
            InteractiveViewer(
              transformationController: _transformController,
              constrained: false,
              boundaryMargin: const EdgeInsets.all(600),
              minScale: 0.18,
              maxScale: 2.2,
              child: SizedBox(
                width: layout.canvasSize.width,
                height: layout.canvasSize.height,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _CleanTreePainter(
                          layout: layout,
                          isDark: isDark,
                          showGenerationBands:
                              ctrl.colorMode == BranchColorMode.byGeneration,
                          focusedBranchIds: focusedBranchIds,
                          marriages: ctrl.showMarriageArcs
                              ? ctrl.intel.intraFamilyMarriages
                              : const [],
                        ),
                      ),
                    ),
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
                top: AppSpacing.md,
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                child: _ActiveBannerCard(
                  icon: Icons.hub_outlined,
                  accentColor: AppColors.brass,
                  title: 'صلة القرابة: ${ctrl.activeKinship!.relationshipTitle}',
                  subtitle: ctrl.activeKinship!.detailedExplanation,
                  onClose: ctrl.clearKinshipComparison,
                ),
              ),

            // Architectural stacked zoom control bar (bottom-left)
            Positioned(
              left: AppSpacing.lg,
              bottom: AppSpacing.lg,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surface(isDark),
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(
                    color: AppColors.border(isDark),
                    width: AppSizes.strokeHairline,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MiniToolBtn(
                      icon: Icons.add_rounded,
                      tooltip: 'تكبير',
                      onTap: () => _zoomBy(1.25),
                    ),
                    Container(
                      width: 40,
                      height: AppSizes.strokeHairline,
                      color: AppColors.border(isDark),
                    ),
                    _MiniToolBtn(
                      icon: Icons.remove_rounded,
                      tooltip: 'تصغير',
                      onTap: () => _zoomBy(0.8),
                    ),
                    Container(
                      width: 40,
                      height: AppSizes.strokeHairline,
                      color: AppColors.border(isDark),
                    ),
                    _MiniToolBtn(
                      icon: Icons.center_focus_weak_outlined,
                      tooltip: 'ملاءمة الشجرة كاملة',
                      onTap: () => _fitToScreen(animate: true),
                    ),
                    Container(
                      width: 40,
                      height: AppSizes.strokeHairline,
                      color: AppColors.border(isDark),
                    ),
                    _MiniToolBtn(
                      icon: ctrl.collapsedNodeIds.isEmpty
                          ? Icons.unfold_less_rounded
                          : Icons.unfold_more_rounded,
                      tooltip: ctrl.collapsedNodeIds.isEmpty
                          ? 'طيّ الفروع'
                          : 'توسيع الكل',
                      onTap: () {
                        if (ctrl.collapsedNodeIds.isEmpty) {
                          ctrl.collapseToGeneration(2);
                        } else {
                          ctrl.expandAll();
                        }
                      },
                    ),
                  ],
                ),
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

/// Clean architectural pedigree painter using crisp rounded-corner orthogonal elbows
/// plus graceful dashed rose arcs for intra-family marriages.
class _CleanTreePainter extends CustomPainter {
  const _CleanTreePainter({
    required this.layout,
    required this.isDark,
    required this.showGenerationBands,
    required this.focusedBranchIds,
    required this.marriages,
  });

  final TreeLayoutResult layout;
  final bool isDark;
  final bool showGenerationBands;
  final Set<String> focusedBranchIds;
  final List<IntraFamilyMarriage> marriages;

  @override
  void paint(Canvas canvas, Size size) {
    // Soft minimal dot grid
    final dotPaint = Paint()
      ..color = (isDark ? Colors.white : const Color(0xFF94A3B8))
          .withValues(alpha: isDark ? 0.08 : 0.20)
      ..strokeCap = StrokeCap.round;

    const spacing = 32.0;
    for (double x = spacing; x < size.width; x += spacing) {
      for (double y = spacing; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 0.9, dotPaint);
      }
    }

    if (showGenerationBands) {
      for (final band in layout.generationBands) {
        final bandPaint = Paint()
          ..color = (isDark ? Colors.white : const Color(0xFF1B4332))
              .withValues(alpha: band.generation.isEven ? 0.035 : 0.012);
        if (!layout.isHorizontal) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(24, band.startCoord, size.width - 48, band.extent),
              const Radius.circular(14),
            ),
            bandPaint,
          );
          _drawBandLabel(
            canvas,
            band.label,
            Offset(size.width - 36, band.startCoord + 8),
          );
        } else {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(band.startCoord, 24, band.extent, size.height - 48),
              const Radius.circular(14),
            ),
            bandPaint,
          );
          _drawBandLabel(
            canvas,
            band.label,
            Offset(band.startCoord + band.extent - 10, 32),
          );
        }
      }
    }

    // Draw normal edges then highlighted edges
    for (final e in layout.edges) {
      if (!e.isHighlighted) _drawOrthogonalEdge(canvas, e, highlighted: false);
    }
    for (final e in layout.edges) {
      if (e.isHighlighted) _drawOrthogonalEdge(canvas, e, highlighted: true);
    }

    // Draw intra-family marriage dashed arcs on top
    for (final m in marriages) {
      _drawMarriageArc(canvas, m);
    }
  }

  void _drawMarriageArc(Canvas canvas, IntraFamilyMarriage marriage) {
    final nodeA = layout.nodes[marriage.memberAId];
    final nodeB = layout.nodes[marriage.memberBId];
    if (nodeA == null || nodeB == null) return;

    final isDimmed = focusedBranchIds.isNotEmpty &&
        !(focusedBranchIds.contains(marriage.memberAId) ||
            focusedBranchIds.contains(marriage.memberBId));

    // Anchor at closest side edges of the two cards
    final aOnLeft = nodeA.center.dx <= nodeB.center.dx;
    final start = aOnLeft
        ? Offset(nodeA.rect.right, nodeA.center.dy)
        : Offset(nodeA.rect.left, nodeA.center.dy);
    final end = aOnLeft
        ? Offset(nodeB.rect.left, nodeB.center.dy)
        : Offset(nodeB.rect.right, nodeB.center.dy);

    final dist = (end - start).distance;
    final midX = (start.dx + end.dx) / 2;
    final midY = (start.dy + end.dy) / 2;
    final arcLift = math.min(54.0, math.max(22.0, dist * 0.16));
    final control = Offset(midX, midY - arcLift);

    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);

    final rose = const Color(0xFF9F3A56).withValues(
      alpha: isDimmed ? 0.18 : (isDark ? 0.85 : 0.78),
    );
    final dashPaint = Paint()
      ..color = rose
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    // Draw dashed quadratic curve
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      const dashLen = 6.0;
      const gapLen = 4.5;
      while (distance < metric.length) {
        final next = math.min(distance + dashLen, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), dashPaint);
        distance += dashLen + gapLen;
      }

      // Draw crisp heart badge at arc midpoint
      final midTangent = metric.getTangentForOffset(metric.length / 2);
      if (midTangent != null) {
        final mp = midTangent.position;
        canvas.drawCircle(
          mp,
          9.5,
          Paint()..color = isDark ? const Color(0xFF181D1B) : Colors.white,
        );
        canvas.drawCircle(
          mp,
          9.5,
          Paint()
            ..color = rose
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        final tp = TextPainter(
          text: TextSpan(
            text: '♥',
            style: TextStyle(fontSize: 10, color: rose),
          ),
          textDirection: TextDirection.rtl,
        )..layout();
        tp.paint(canvas, Offset(mp.dx - tp.width / 2, mp.dy - tp.height / 2));
      }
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
          color: (isDark ? Colors.white : const Color(0xFF0F172A))
              .withValues(alpha: 0.45),
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, Offset(topRight.dx - tp.width, topRight.dy));
  }

  void _drawOrthogonalEdge(
    Canvas canvas,
    TreeEdge edge, {
    required bool highlighted,
  }) {
    final isDimmed = focusedBranchIds.isNotEmpty &&
        !(focusedBranchIds.contains(edge.fromId) &&
            focusedBranchIds.contains(edge.toId));

    final path = Path()..moveTo(edge.start.dx, edge.start.dy);

    if (!layout.isHorizontal) {
      final midY = (edge.start.dy + edge.end.dy) / 2;
      final dx = edge.end.dx - edge.start.dx;
      final radius =
          math.min(12.0, math.min(dx.abs() / 2, (midY - edge.start.dy).abs()));

      if (dx.abs() < 1.5) {
        path.lineTo(edge.end.dx, edge.end.dy);
      } else {
        final dir = dx > 0 ? 1.0 : -1.0;
        path
          ..lineTo(edge.start.dx, midY - radius)
          ..quadraticBezierTo(
            edge.start.dx,
            midY,
            edge.start.dx + dir * radius,
            midY,
          )
          ..lineTo(edge.end.dx - dir * radius, midY)
          ..quadraticBezierTo(
            edge.end.dx,
            midY,
            edge.end.dx,
            midY + radius,
          )
          ..lineTo(edge.end.dx, edge.end.dy);
      }
    } else {
      final midX = (edge.start.dx + edge.end.dx) / 2;
      final dy = edge.end.dy - edge.start.dy;
      final radius = math.min(
          12.0, math.min(dy.abs() / 2, (edge.start.dx - midX).abs()));

      if (dy.abs() < 1.5) {
        path.lineTo(edge.end.dx, edge.end.dy);
      } else {
        final dirY = dy > 0 ? 1.0 : -1.0;
        path
          ..lineTo(midX + radius, edge.start.dy)
          ..quadraticBezierTo(
            midX,
            edge.start.dy,
            midX,
            edge.start.dy + dirY * radius,
          )
          ..lineTo(midX, edge.end.dy - dirY * radius)
          ..quadraticBezierTo(
            midX,
            edge.end.dy,
            midX - radius,
            edge.end.dy,
          )
          ..lineTo(edge.end.dx, edge.end.dy);
      }
    }

    final baseStroke = (2.6 - (edge.generation - 2) * 0.25).clamp(1.6, 2.6);

    if (highlighted) {
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF8C6A32).withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = baseStroke + 4.5
          ..strokeCap = StrokeCap.round,
      );
    }

    final paint = Paint()
      ..color = highlighted
          ? const Color(0xFF8C6A32)
          : edge.color.withValues(
              alpha: isDimmed ? 0.14 : (isDark ? 0.80 : 0.72),
            )
      ..style = PaintingStyle.stroke
      ..strokeWidth = highlighted ? baseStroke + 1.0 : baseStroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, paint);
    canvas.drawCircle(edge.end, 2.8, Paint()..color = paint.color);
  }

  @override
  bool shouldRepaint(covariant _CleanTreePainter oldDelegate) {
    return oldDelegate.layout != layout ||
        oldDelegate.isDark != isDark ||
        oldDelegate.showGenerationBands != showGenerationBands ||
        oldDelegate.focusedBranchIds != focusedBranchIds ||
        oldDelegate.marriages != marriages;
  }
}

class _MiniToolBtn extends StatelessWidget {
  const _MiniToolBtn({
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
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 19, color: AppColors.ink(isDark)),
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
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: accentColor, width: AppSizes.strokeActive),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accentColor, size: 20),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.body.copyWith(
                    color: AppColors.ink(isDark),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkMuted(isDark),
                    fontWeight: FontWeight.w400,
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
    );
  }
}
