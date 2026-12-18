import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

/// Interactive Constraint Graph rendered with CustomPainter inside an
/// InteractiveViewer. Strictly visualizes exclusion rules only (never pairings).
class ConstraintGraphWidget extends StatefulWidget {
  final List<GroupMember> members;
  final List<ExclusionEdge> exclusions;
  final String? selectedMemberSub;
  final String? adminSub;
  final bool isInfeasible;
  final String? conflictMessage;
  final ValueChanged<GroupMember?> onSelectMember;

  const ConstraintGraphWidget({
    super.key,
    required this.members,
    required this.exclusions,
    required this.selectedMemberSub,
    required this.onSelectMember,
    this.adminSub,
    this.isInfeasible = false,
    this.conflictMessage,
  });

  @override
  State<ConstraintGraphWidget> createState() => _ConstraintGraphWidgetState();
}

class _ConstraintGraphWidgetState extends State<ConstraintGraphWidget>
    with SingleTickerProviderStateMixin {
  final TransformationController _transformController =
      TransformationController();
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.isInfeasible) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant ConstraintGraphWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isInfeasible && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isInfeasible && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _transformController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _resetView() {
    _transformController.value = Matrix4.identity();
  }

  double _nodeRadiusForCount(int count) {
    if (count >= 13) return 13.5;
    if (count >= 9) return 15.5;
    return 18.0;
  }

  _CircleLayout _computeLayout(Size size) {
    final count = widget.members.length;
    final center = Offset(size.width / 2, size.height / 2);
    if (count == 0) {
      return _CircleLayout(center: center, radius: 0, positions: const []);
    }
    if (count == 1) {
      return _CircleLayout(center: center, radius: 0, positions: [center]);
    }

    final nodeRadius = _nodeRadiusForCount(count);
    final horizMargin = nodeRadius + 46.0;
    final vertMargin = nodeRadius + 30.0;
    final radius = math.max(
      44.0,
      math.min(size.width / 2 - horizMargin, size.height / 2 - vertMargin),
    );

    final positions = List.generate(count, (i) {
      final angle = -math.pi / 2 + (2 * math.pi * i / count);
      return Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
    });

    return _CircleLayout(
      center: center,
      radius: radius,
      positions: positions,
    );
  }

  int _selectedRuleCount(List<_GraphEdge> graphEdges, String memberSub) {
    return graphEdges
        .where((e) => e.fromSub == memberSub || e.toSub == memberSub)
        .length;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.members.isEmpty) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.warmCream,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: Text(
          'Participants will appear here as they join.',
          textAlign: TextAlign.center,
          style: AppTypography.bodyMd(),
        ),
      );
    }

    final graphHeight = widget.members.length >= 12
        ? 356.0
        : (widget.members.length >= 8 ? 340.0 : 320.0);

    final graphEdges = _buildGraphEdges(widget.members, widget.exclusions);
    final selectedMember = widget.selectedMemberSub == null
        ? null
        : widget.members
            .where((m) => m.sub == widget.selectedMemberSub)
            .firstOrNull;
    final selectedCount = selectedMember == null
        ? 0
        : _selectedRuleCount(graphEdges, selectedMember.sub);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Compact wrapping legend above canvas
        Wrap(
          spacing: 14,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const _LegendItem(
              color: Color(0xFFE11D48),
              label: 'Mutual',
              isDashed: false,
              showDot: true,
            ),
            const _LegendItem(
              color: Color(0xFFD97706),
              label: 'One-way',
              isDashed: true,
              showArrow: true,
            ),
            const _LegendItem(
              color: AppColors.crimsonPrimary,
              label: 'Selected',
              isNodeRing: true,
            ),
            if (widget.isInfeasible)
              const _LegendItem(
                color: AppColors.dangerCrimson,
                label: 'Conflict',
                isDashed: false,
                isThick: true,
              ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = math.max(240.0, constraints.maxWidth);
            final size = Size(width, graphHeight);
            final layout = _computeLayout(size);
            final nodeRadius = _nodeRadiusForCount(widget.members.length);

            return Container(
              width: double.infinity,
              height: graphHeight,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.warmCream,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: widget.isInfeasible
                      ? AppColors.dangerCrimson.withValues(alpha: 0.6)
                      : AppColors.outlineVariant,
                ),
              ),
              child: Stack(
                children: [
                  InteractiveViewer(
                    transformationController: _transformController,
                    minScale: 0.8,
                    maxScale: 3.5,
                    boundaryMargin: const EdgeInsets.all(48),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) {
                        final local = details.localPosition;
                        for (var i = 0; i < widget.members.length; i++) {
                          if ((local - layout.positions[i]).distance <=
                              nodeRadius + 10) {
                            final tapped = widget.members[i];
                            widget.onSelectMember(
                              widget.selectedMemberSub == tapped.sub
                                  ? null
                                  : tapped,
                            );
                            return;
                          }
                        }
                        if (widget.selectedMemberSub != null) {
                          widget.onSelectMember(null);
                        }
                      },
                      child: AnimatedBuilder(
                        animation: _pulseController,
                        builder: (_, _) => CustomPaint(
                          size: size,
                          painter: _ConstraintGraphPainter(
                            members: widget.members,
                            edges: graphEdges,
                            layout: layout,
                            nodeRadius: nodeRadius,
                            selectedSub: widget.selectedMemberSub,
                            adminSub: widget.adminSub,
                            isInfeasible: widget.isInfeasible,
                            conflictMessage: widget.conflictMessage,
                            pulseValue: _pulseController.value,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: AppColors.snowWhite.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        onTap: _resetView,
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.outlineVariant),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.center_focus_strong_outlined,
                                size: 14,
                                color: AppColors.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Reset view',
                                style: AppTypography.labelSm(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        if (selectedMember != null) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.person_pin_circle_outlined,
                      size: 15,
                      color: AppColors.crimsonPrimary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${selectedMember.name} · $selectedCount ${selectedCount == 1 ? 'exclusion rule' : 'exclusion rules'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelMd(
                          color: AppColors.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => widget.onSelectMember(null),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 15,
                        color: AppColors.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool isDashed;
  final bool showDot;
  final bool showArrow;
  final bool isNodeRing;
  final bool isThick;

  const _LegendItem({
    required this.color,
    required this.label,
    this.isDashed = false,
    this.showDot = false,
    this.showArrow = false,
    this.isNodeRing = false,
    this.isThick = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isNodeRing)
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryContainer,
              border: Border.all(color: color, width: 2),
            ),
          )
        else
          SizedBox(
            width: 22,
            height: 12,
            child: CustomPaint(
              painter: _LegendLinePainter(
                color: color,
                isDashed: isDashed,
                showDot: showDot,
                showArrow: showArrow,
                isThick: isThick,
              ),
            ),
          ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTypography.labelSm(color: AppColors.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _LegendLinePainter extends CustomPainter {
  final Color color;
  final bool isDashed;
  final bool showDot;
  final bool showArrow;
  final bool isThick;

  _LegendLinePainter({
    required this.color,
    required this.isDashed,
    required this.showDot,
    required this.showArrow,
    required this.isThick,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final paint = Paint()
      ..color = color
      ..strokeWidth = isThick ? 2.6 : 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (isDashed) {
      canvas.drawLine(Offset(0, y), Offset(6, y), paint);
      canvas.drawLine(Offset(9, y), Offset(15, y), paint);
    } else {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    if (showDot) {
      canvas.drawCircle(
        Offset(size.width / 2, y),
        2.5,
        Paint()..color = color,
      );
    }

    if (showArrow) {
      final path = Path()
        ..moveTo(size.width, y)
        ..lineTo(size.width - 5, y - 3)
        ..lineTo(size.width - 5, y + 3)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _LegendLinePainter oldDelegate) => false;
}

class _CircleLayout {
  final Offset center;
  final double radius;
  final List<Offset> positions;

  const _CircleLayout({
    required this.center,
    required this.radius,
    required this.positions,
  });
}

class _GraphEdge {
  final int fromIndex;
  final int toIndex;
  final String fromSub;
  final String toSub;
  final bool isMutual;

  const _GraphEdge({
    required this.fromIndex,
    required this.toIndex,
    required this.fromSub,
    required this.toSub,
    required this.isMutual,
  });
}

List<_GraphEdge> _buildGraphEdges(
  List<GroupMember> members,
  List<ExclusionEdge> exclusions,
) {
  final indexBySub = <String, int>{};
  for (var i = 0; i < members.length; i++) {
    indexBySub[members[i].sub] = i;
    indexBySub[members[i].name.toLowerCase()] = i;
  }

  final directedPairs = <String>{};
  final rawNormalized = <({int fromIdx, int toIdx})>[];

  for (final e in exclusions) {
    final fromIdx = indexBySub[e.from] ?? indexBySub[e.from.toLowerCase()];
    final toIdx = indexBySub[e.to] ?? indexBySub[e.to.toLowerCase()];
    if (fromIdx == null || toIdx == null || fromIdx == toIdx) continue;
    directedPairs.add('$fromIdx:$toIdx');
    rawNormalized.add((fromIdx: fromIdx, toIdx: toIdx));
  }

  final seen = <String>{};
  final edges = <_GraphEdge>[];
  for (final item in rawNormalized) {
    final reverseExists = directedPairs.contains('${item.toIdx}:${item.fromIdx}');
    if (reverseExists) {
      final minIdx = math.min(item.fromIdx, item.toIdx);
      final maxIdx = math.max(item.fromIdx, item.toIdx);
      if (!seen.add('M:$minIdx:$maxIdx')) continue;
      edges.add(_GraphEdge(
        fromIndex: item.fromIdx,
        toIndex: item.toIdx,
        fromSub: members[item.fromIdx].sub,
        toSub: members[item.toIdx].sub,
        isMutual: true,
      ));
    } else {
      if (!seen.add('O:${item.fromIdx}:${item.toIdx}')) continue;
      edges.add(_GraphEdge(
        fromIndex: item.fromIdx,
        toIndex: item.toIdx,
        fromSub: members[item.fromIdx].sub,
        toSub: members[item.toIdx].sub,
        isMutual: false,
      ));
    }
  }
  return edges;
}

class _NodePalette {
  final Color fill;
  final Color stroke;
  final Color text;
  const _NodePalette(this.fill, this.stroke, this.text);
}

const List<_NodePalette> _palettes = [
  _NodePalette(
    AppColors.primaryContainer,
    AppColors.crimsonPrimary,
    AppColors.crimsonPrimary,
  ),
  _NodePalette(
    AppColors.goldContainer,
    AppColors.warmGold,
    AppColors.onGoldContainer,
  ),
  _NodePalette(
    AppColors.successContainer,
    AppColors.emeraldGreen,
    AppColors.onSuccessContainer,
  ),
  _NodePalette(
    Color(0xFFE0F2FE),
    AppColors.winterBlue,
    AppColors.winterBlue,
  ),
];

class _ConstraintGraphPainter extends CustomPainter {
  final List<GroupMember> members;
  final List<_GraphEdge> edges;
  final _CircleLayout layout;
  final double nodeRadius;
  final String? selectedSub;
  final String? adminSub;
  final bool isInfeasible;
  final String? conflictMessage;
  final double pulseValue;

  _ConstraintGraphPainter({
    required this.members,
    required this.edges,
    required this.layout,
    required this.nodeRadius,
    required this.selectedSub,
    required this.adminSub,
    required this.isInfeasible,
    required this.conflictMessage,
    required this.pulseValue,
  });

  Set<int> _conflictingNodeIndices() {
    if (!isInfeasible) return const {};
    final msg = (conflictMessage ?? '').toLowerCase();
    final matched = <int>{};
    if (msg.isNotEmpty) {
      for (var i = 0; i < members.length; i++) {
        final name = members[i].name.trim().toLowerCase();
        final sub = members[i].sub.trim().toLowerCase();
        if ((name.isNotEmpty && msg.contains(name)) ||
            (sub.isNotEmpty && msg.contains(sub))) {
          matched.add(i);
        }
      }
    }
    if (matched.isNotEmpty) return matched;
    // Fallback if conflict message does not name a member: highlight all edge participants.
    for (final e in edges) {
      matched.add(e.fromIndex);
      matched.add(e.toIndex);
    }
    return matched;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final conflictNodes = _conflictingNodeIndices();
    final connectedToSelected = <int>{};
    if (selectedSub != null) {
      for (final e in edges) {
        if (e.fromSub == selectedSub || e.toSub == selectedSub) {
          connectedToSelected.add(e.fromIndex);
          connectedToSelected.add(e.toIndex);
        }
      }
    }

    // 1. Draw curved quadratic bezier exclusion edges
    for (var idx = 0; idx < edges.length; idx++) {
      final edge = edges[idx];
      final p1 = layout.positions[edge.fromIndex];
      final p2 = layout.positions[edge.toIndex];

      final isEdgeHighlighted = selectedSub == null ||
          edge.fromSub == selectedSub ||
          edge.toSub == selectedSub;
      final isEdgeConflict = isInfeasible &&
          (conflictNodes.contains(edge.fromIndex) ||
              conflictNodes.contains(edge.toIndex));

      final control = _computeControlPoint(p1, p2, idx);
      final baseColor = isEdgeConflict
          ? AppColors.dangerCrimson
          : (edge.isMutual
              ? const Color(0xFFE11D48)
              : const Color(0xFFD97706));

      final alpha = isEdgeHighlighted ? 0.94 : 0.16;
      final strokeWidth = isEdgeConflict
          ? (isEdgeHighlighted ? (2.5 + 1.4 * pulseValue) : 1.5)
          : (isEdgeHighlighted ? (edge.isMutual ? 2.1 : 1.8) : 1.1);

      if (isEdgeConflict && isEdgeHighlighted) {
        final glowPaint = Paint()
          ..color = AppColors.dangerCrimson.withValues(
            alpha: 0.18 + 0.16 * pulseValue,
          )
          ..strokeWidth = strokeWidth + 4.0
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        final fullGlowPath = Path()
          ..moveTo(p1.dx, p1.dy)
          ..quadraticBezierTo(control.dx, control.dy, p2.dx, p2.dy);
        canvas.drawPath(fullGlowPath, glowPaint);
      }

      final edgePaint = Paint()
        ..color = baseColor.withValues(alpha: alpha)
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      final tRange = _trimmedTRange(p1, control, p2, nodeRadius + 3.0);
      final tStart = tRange.$1;
      final tEnd = tRange.$2;
      if (tEnd <= tStart) continue;

      if (edge.isMutual) {
        final subPath = _extractSubBezier(p1, control, p2, tStart, tEnd);
        canvas.drawPath(subPath, edgePaint);

        if (isEdgeHighlighted) {
          // Clean midpoint dot + double arrows
          final midPt = _evalBezier(p1, control, p2, 0.5);
          canvas.drawCircle(
            midPt,
            3.2,
            Paint()..color = baseColor,
          );
          final endTan = _evalBezierTangent(p1, control, p2, tEnd);
          final endPt = _evalBezier(p1, control, p2, tEnd);
          _drawArrowhead(canvas, endPt, endTan, baseColor, size: 6.5);

          final startTan = -_evalBezierTangent(p1, control, p2, tStart);
          final startPt = _evalBezier(p1, control, p2, tStart);
          _drawArrowhead(canvas, startPt, startTan, baseColor, size: 6.5);
        }
      } else {
        _drawDashedBezier(
          canvas,
          p1,
          control,
          p2,
          tStart,
          tEnd,
          edgePaint,
        );
        if (isEdgeHighlighted) {
          final endTan = _evalBezierTangent(p1, control, p2, tEnd);
          final endPt = _evalBezier(p1, control, p2, tEnd);
          _drawArrowhead(canvas, endPt, endTan, baseColor, size: 7.5);
        }
      }
    }

    // 2. Draw nodes & radial pill labels on top
    final count = members.length;
    final labelOrbit = layout.radius + nodeRadius + 15.0;
    final maxPillWidth = count <= 1
        ? 92.0
        : ((2 * math.pi * labelOrbit / count) - 6.0).clamp(46.0, 82.0);

    for (var i = 0; i < count; i++) {
      final member = members[i];
      final center = layout.positions[i];
      final palette = _palettes[i % _palettes.length];
      final isSelected = selectedSub == member.sub;
      final isDimmed = selectedSub != null &&
          !isSelected &&
          !connectedToSelected.contains(i);
      final isOrganizer = member.isAdmin ||
          (adminSub != null &&
              adminSub!.isNotEmpty &&
              member.sub == adminSub);
      final isNodeConflict = isInfeasible && conflictNodes.contains(i);

      final nodeAlpha = isDimmed ? 0.35 : 1.0;

      if (isSelected) {
        canvas.drawCircle(
          center,
          nodeRadius + 5,
          Paint()..color = AppColors.crimsonPrimary.withValues(alpha: 0.22),
        );
      } else if (isNodeConflict) {
        canvas.drawCircle(
          center,
          nodeRadius + 4,
          Paint()
            ..color = AppColors.dangerCrimson.withValues(
              alpha: 0.16 + 0.14 * pulseValue,
            ),
        );
      }

      // Organizer gold outer ring
      if (isOrganizer) {
        canvas.drawCircle(
          center,
          nodeRadius + 2.5,
          Paint()
            ..color = AppColors.warmGold.withValues(alpha: nodeAlpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }

      canvas.drawCircle(
        center,
        nodeRadius,
        Paint()..color = palette.fill.withValues(alpha: nodeAlpha),
      );
      canvas.drawCircle(
        center,
        nodeRadius,
        Paint()
          ..color = (isSelected
                  ? AppColors.crimsonPrimary
                  : isOrganizer
                      ? AppColors.goldStroke
                      : palette.stroke)
              .withValues(alpha: nodeAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 2.6 : 1.8,
      );

      // Initial text inside avatar
      final initialTp = TextPainter(
        text: TextSpan(
          text: member.initial,
          style: AppTypography.titleMd(
            color: palette.text.withValues(alpha: nodeAlpha),
          ).copyWith(fontSize: nodeRadius < 15 ? 12.5 : 14.5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      initialTp.paint(
        canvas,
        center - Offset(initialTp.width / 2, initialTp.height / 2),
      );

      // Organizer tiny crown/star badge at top-right of node
      if (isOrganizer) {
        final badgeCenter =
            center + Offset(nodeRadius * 0.72, -nodeRadius * 0.72);
        canvas.drawCircle(
          badgeCenter,
          5.2,
          Paint()..color = AppColors.warmGold.withValues(alpha: nodeAlpha),
        );
        canvas.drawCircle(
          badgeCenter,
          5.2,
          Paint()
            ..color = AppColors.snowWhite.withValues(alpha: nodeAlpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }

      // Radially outside pill label, clamped safely within canvas bounds
      _drawRadialNamePill(
        canvas: canvas,
        canvasSize: size,
        nodeCenter: center,
        index: i,
        count: count,
        name: member.name,
        maxPillWidth: maxPillWidth,
        isSelected: isSelected,
        isDimmed: isDimmed,
        isOrganizer: isOrganizer,
      );
    }
  }

  Offset _computeControlPoint(Offset p1, Offset p2, int edgeIndex) {
    final mid = (p1 + p2) / 2;
    final delta = p2 - p1;
    final len = delta.distance;
    if (len < 1) return mid;
    final normal = Offset(-delta.dy / len, delta.dx / len);
    final toCenter = layout.center - mid;

    // For chords passing near the center, offset along perpendicular normal
    // so crossing lines separate cleanly.
    if (toCenter.distance < math.max(24.0, layout.radius * 0.35)) {
      final sign = edgeIndex.isEven ? 1.0 : -1.0;
      final offsetMag = 20.0 + (edgeIndex % 3) * 10.0;
      return mid + normal * (sign * offsetMag);
    }

    final stagger = ((edgeIndex % 3) - 1) * 8.0;
    return mid + toCenter * 0.36 + normal * stagger;
  }

  (double, double) _trimmedTRange(
    Offset p0,
    Offset c,
    Offset p2,
    double trimDist,
  ) {
    const steps = 40;
    var totalLen = 0.0;
    var prev = p0;
    final lengths = List<double>.filled(steps + 1, 0);
    for (var i = 1; i <= steps; i++) {
      final pt = _evalBezier(p0, c, p2, i / steps);
      totalLen += (pt - prev).distance;
      lengths[i] = totalLen;
      prev = pt;
    }
    if (totalLen <= trimDist * 2 + 4) return (0.15, 0.85);

    var tStart = 0.0;
    var tEnd = 1.0;
    for (var i = 0; i <= steps; i++) {
      if (lengths[i] >= trimDist) {
        tStart = i / steps;
        break;
      }
    }
    for (var i = steps; i >= 0; i--) {
      if (totalLen - lengths[i] >= trimDist) {
        tEnd = i / steps;
        break;
      }
    }
    return (tStart, tEnd);
  }

  Path _extractSubBezier(
    Offset p0,
    Offset c,
    Offset p2,
    double tStart,
    double tEnd,
  ) {
    final path = Path();
    const segs = 24;
    for (var i = 0; i <= segs; i++) {
      final t = tStart + (tEnd - tStart) * (i / segs);
      final pt = _evalBezier(p0, c, p2, t);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    return path;
  }

  void _drawDashedBezier(
    Canvas canvas,
    Offset p0,
    Offset c,
    Offset p2,
    double tStart,
    double tEnd,
    Paint paint,
  ) {
    const samples = 48;
    const dashLen = 6.0;
    const gapLen = 4.5;

    var prev = _evalBezier(p0, c, p2, tStart);
    var drawing = true;
    var remaining = dashLen;

    for (var i = 1; i <= samples; i++) {
      final t = tStart + (tEnd - tStart) * (i / samples);
      final curr = _evalBezier(p0, c, p2, t);
      var segStart = prev;
      var segVec = curr - prev;
      var segLen = segVec.distance;

      while (segLen > 0.001) {
        if (segLen <= remaining) {
          if (drawing) {
            canvas.drawLine(segStart, curr, paint);
          }
          remaining -= segLen;
          segLen = 0;
        } else {
          final step = segVec * (remaining / segLen);
          final splitPt = segStart + step;
          if (drawing) {
            canvas.drawLine(segStart, splitPt, paint);
          }
          segStart = splitPt;
          segVec = curr - segStart;
          segLen = segVec.distance;
          drawing = !drawing;
          remaining = drawing ? dashLen : gapLen;
        }
      }
      prev = curr;
    }
  }

  Offset _evalBezier(Offset p0, Offset c, Offset p2, double t) {
    final mt = 1 - t;
    return p0 * (mt * mt) + c * (2 * mt * t) + p2 * (t * t);
  }

  Offset _evalBezierTangent(Offset p0, Offset c, Offset p2, double t) {
    final mt = 1 - t;
    return (c - p0) * (2 * mt) + (p2 - c) * (2 * t);
  }

  void _drawArrowhead(
    Canvas canvas,
    Offset tip,
    Offset tangent,
    Color color, {
    double size = 7.0,
  }) {
    final len = tangent.distance;
    if (len < 0.001) return;
    final dir = tangent / len;
    final perp = Offset(-dir.dy, dir.dx);
    final base = tip - dir * size;

    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(base.dx + perp.dx * (size * 0.55),
          base.dy + perp.dy * (size * 0.55))
      ..lineTo(base.dx - perp.dx * (size * 0.55),
          base.dy - perp.dy * (size * 0.55))
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawRadialNamePill({
    required Canvas canvas,
    required Size canvasSize,
    required Offset nodeCenter,
    required int index,
    required int count,
    required String name,
    required double maxPillWidth,
    required bool isSelected,
    required bool isDimmed,
    required bool isOrganizer,
  }) {
    final angle =
        count <= 1 ? math.pi / 2 : -math.pi / 2 + (2 * math.pi * index / count);
    final cosA = math.cos(angle);
    final sinA = math.sin(angle);

    final labelTp = TextPainter(
      text: TextSpan(
        text: name,
        style: AppTypography.labelSm(
          color: isSelected
              ? AppColors.snowWhite
              : isOrganizer
                  ? AppColors.onGoldContainer
                  : AppColors.onSurface,
        ).copyWith(fontSize: count >= 12 ? 10.0 : 11.0, height: 1.1),
      ),
      maxLines: 1,
      ellipsis: '…',
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxPillWidth - 10);

    final pillW = labelTp.width + 10;
    final pillH = labelTp.height + 6;

    // Anchor pill radially outward based on angle so it never covers the node or edges.
    final radialDist = nodeRadius + 6.0;
    var anchorX = nodeCenter.dx + cosA * radialDist;
    var anchorY = nodeCenter.dy + sinA * radialDist;

    // Shift center of pill radially depending on quadrant
    final cx = anchorX + cosA * (pillW / 2) * (cosA.abs() > 0.25 ? 0.95 : 0.3);
    final cy = anchorY + sinA * (pillH / 2) * (sinA.abs() > 0.25 ? 1.05 : 0.4);

    final clampedLeft =
        (cx - pillW / 2).clamp(4.0, canvasSize.width - pillW - 4.0);
    final clampedTop =
        (cy - pillH / 2).clamp(4.0, canvasSize.height - pillH - 4.0);

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(clampedLeft, clampedTop, pillW, pillH),
      const Radius.circular(999),
    );

    final alpha = isDimmed ? 0.38 : 0.96;
    final bgColor = isSelected
        ? AppColors.crimsonPrimary
        : isOrganizer
            ? AppColors.goldContainer
            : AppColors.snowWhite;
    final borderColor = isSelected
        ? AppColors.crimsonPrimary
        : isOrganizer
            ? AppColors.warmGold
            : AppColors.outlineVariant;

    canvas.drawRRect(
      rect,
      Paint()..color = bgColor.withValues(alpha: alpha),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..color = borderColor.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    labelTp.paint(
      canvas,
      Offset(
        clampedLeft + (pillW - labelTp.width) / 2,
        clampedTop + (pillH - labelTp.height) / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _ConstraintGraphPainter oldDelegate) {
    return oldDelegate.members != members ||
        oldDelegate.edges != edges ||
        oldDelegate.selectedSub != selectedSub ||
        oldDelegate.adminSub != adminSub ||
        oldDelegate.isInfeasible != isInfeasible ||
        oldDelegate.pulseValue != pulseValue;
  }
}
