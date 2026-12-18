import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

/// Interactive Constraint Graph rendered with CustomPainter.
/// Displays circular participant nodes and red dashed exclusion lines.
class ConstraintGraphWidget extends StatelessWidget {
  final List<GroupMember> members;
  final List<ExclusionEdge> exclusions;
  final String? selectedMemberSub;
  final ValueChanged<GroupMember> onSelectMember;

  const ConstraintGraphWidget({
    super.key,
    required this.members,
    required this.exclusions,
    required this.selectedMemberSub,
    required this.onSelectMember,
  });

  List<Offset> _computePositions(Size size) {
    final count = members.length;
    if (count == 0) return const [];
    if (count == 1) {
      return [Offset(size.width / 2, size.height / 2)];
    }

    // Use the clean 2-column grid for 2..6 members (matching Stitch design)
    // and an evenly spaced ellipse for larger groups.
    if (count <= 6) {
      final leftX = size.width * 0.2;
      final rightX = size.width * 0.8;
      final rows = (count + 1) ~/ 2;
      const topPad = 36.0;
      const bottomPad = 44.0;
      final usableH = math.max(80.0, size.height - topPad - bottomPad);
      return List.generate(count, (i) {
        final isLeft = i.isEven;
        final row = i ~/ 2;
        final y = rows == 1
            ? size.height / 2
            : topPad + (usableH * row / (rows - 1));
        return Offset(isLeft ? leftX : rightX, y);
      });
    }

    final cx = size.width / 2;
    final cy = size.height / 2 - 6;
    final rx = size.width * 0.36;
    final ry = size.height * 0.35;
    return List.generate(count, (i) {
      final angle = -math.pi / 2 + (2 * math.pi * i / count);
      return Offset(cx + rx * math.cos(angle), cy + ry * math.sin(angle));
    });
  }

  @override
  Widget build(BuildContext context) {
    if (members.isEmpty) {
      return Container(
        height: 180,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.warmCream,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: Text(
          'Participants will appear here as they join.',
          style: AppTypography.bodyMd(),
        ),
      );
    }

    final graphHeight = members.length <= 6 ? 240.0 : 280.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final size = Size(width, graphHeight);
        final positions = _computePositions(size);

        return GestureDetector(
          onTapUp: (details) {
            final local = details.localPosition;
            for (var i = 0; i < members.length; i++) {
              if ((local - positions[i]).distance <= 28) {
                onSelectMember(members[i]);
                return;
              }
            }
          },
          child: Container(
            width: double.infinity,
            height: graphHeight,
            decoration: BoxDecoration(
              color: AppColors.warmCream,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: CustomPaint(
              size: size,
              painter: _ConstraintGraphPainter(
                members: members,
                exclusions: exclusions,
                positions: positions,
                selectedSub: selectedMemberSub,
              ),
            ),
          ),
        );
      },
    );
  }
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
    AppColors.primaryContainer,
    AppColors.winterBlue,
    AppColors.winterBlue,
  ),
];

class _ConstraintGraphPainter extends CustomPainter {
  final List<GroupMember> members;
  final List<ExclusionEdge> exclusions;
  final List<Offset> positions;
  final String? selectedSub;

  _ConstraintGraphPainter({
    required this.members,
    required this.exclusions,
    required this.positions,
    required this.selectedSub,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final indexBySub = <String, int>{};
    for (var i = 0; i < members.length; i++) {
      indexBySub[members[i].sub] = i;
      indexBySub[members[i].name.toLowerCase()] = i;
    }

    // Deduplicate bidirectional pairs visually so we don't stack labels twice.
    final drawnPairs = <String>{};
    final pillPositions = <Offset>[];

    for (final edge in exclusions) {
      final fromIdx =
          indexBySub[edge.from] ?? indexBySub[edge.from.toLowerCase()];
      final toIdx = indexBySub[edge.to] ?? indexBySub[edge.to.toLowerCase()];
      if (fromIdx == null || toIdx == null || fromIdx == toIdx) continue;

      final minIdx = math.min(fromIdx, toIdx);
      final maxIdx = math.max(fromIdx, toIdx);
      final pairKey = '$minIdx:$maxIdx';
      if (!drawnPairs.add(pairKey)) continue;

      final p1 = positions[fromIdx];
      final p2 = positions[toIdx];
      final isHighlighted = selectedSub == null ||
          members[fromIdx].sub == selectedSub ||
          members[toIdx].sub == selectedSub;

      final linePaint = Paint()
        ..color = AppColors.dangerCrimson.withValues(
          alpha: isHighlighted ? 0.95 : 0.25,
        )
        ..strokeWidth = isHighlighted ? 2.0 : 1.3
        ..style = PaintingStyle.stroke;

      _drawDashedLine(canvas, p1, p2, linePaint);

      if (isHighlighted) {
        final mid = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
        // Slight offset if another pill is very close
        var adjusted = mid;
        for (final prev in pillPositions) {
          if ((adjusted - prev).distance < 22) {
            adjusted = adjusted.translate(0, 18);
          }
        }
        pillPositions.add(adjusted);
        _drawCannotMatchPill(canvas, adjusted);
      }
    }

    // Draw participant avatar nodes on top
    for (var i = 0; i < members.length; i++) {
      final member = members[i];
      final center = positions[i];
      final palette = _palettes[i % _palettes.length];
      final isSelected = selectedSub == member.sub;

      if (isSelected) {
        canvas.drawCircle(
          center,
          23,
          Paint()..color = palette.stroke.withValues(alpha: 0.20),
        );
      }

      canvas.drawCircle(center, 18, Paint()..color = palette.fill);
      canvas.drawCircle(
        center,
        18,
        Paint()
          ..color = palette.stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 2.8 : 2.0,
      );

      // Initial inside circle
      final initialTp = TextPainter(
        text: TextSpan(
          text: member.initial,
          style: AppTypography.titleMd(color: palette.text),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      initialTp.paint(
        canvas,
        center - Offset(initialTp.width / 2, initialTp.height / 2),
      );

      // Participant name below circle
      final shortName = member.name.length > 12
          ? '${member.name.substring(0, 11)}…'
          : member.name;
      final nameTp = TextPainter(
        text: TextSpan(
          text: shortName,
          style: AppTypography.labelMd(
            color: isSelected ? AppColors.crimsonPrimary : AppColors.onSurface,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      nameTp.paint(
        canvas,
        Offset(center.dx - nameTp.width / 2, center.dy + 22),
      );
    }
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    final totalDist = (p2 - p1).distance;
    if (totalDist <= 0) return;
    final dir = (p2 - p1) / totalDist;
    const dashLen = 6.0;
    const gapLen = 4.0;
    var current = 18.0; // start outside node radius
    final end = totalDist - 18.0;

    while (current < end) {
      final segEnd = math.min(current + dashLen, end);
      canvas.drawLine(p1 + dir * current, p1 + dir * segEnd, paint);
      current += dashLen + gapLen;
    }
  }

  void _drawCannotMatchPill(Canvas canvas, Offset center) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 82, height: 20),
      const Radius.circular(10),
    );
    canvas.drawRRect(rect, Paint()..color = AppColors.primaryContainer);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = AppColors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: 'Cannot match',
        style: AppTypography.labelSm(color: AppColors.onPrimaryContainer),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _ConstraintGraphPainter oldDelegate) {
    return oldDelegate.members != members ||
        oldDelegate.exclusions != exclusions ||
        oldDelegate.selectedSub != selectedSub;
  }
}
