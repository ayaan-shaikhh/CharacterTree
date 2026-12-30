import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/date_utils.dart';

const double _cell = 13;
const double _gap = 3;
const double _pitch = _cell + _gap; // distance between two cells
const double _labelH = 28; // height of the month-label row
const double _rightPad = 24; // so the last month label is never clipped
const List<String> _rowLabels = ['Mon', '', 'Wed', '', 'Fri', '', ''];

/// Colour of a day cell. Empty days are a soft grey, scored days are
/// [base] at four intensities.
Color heatColor(Color base, double? score) {
  if (score == null || score <= 0) return subtle;
  final k = score >= 75 ? 1.0 : score >= 50 ? 0.8 : score >= 25 ? 0.55 : 0.3;
  return Color.lerp(Colors.white, base, k)!;
}

/// Calendar heatmap: one column per week (Mon..Sun), one cell per day, month
/// labels on top. Hovering (or tapping) a day dashed-outlines its whole month
/// and highlights the month label. Scrolls horizontally, starting at today.
class ActivityHeatmap extends StatefulWidget {
  const ActivityHeatmap({
    super.key,
    required this.scores,
    required this.start,
    required this.today,
    required this.color,
    this.onHover,
  });

  /// Score (0-100) per date-only [DateTime]. Missing days count as empty.
  final Map<DateTime, double> scores;
  final DateTime start, today;
  final Color color;

  /// Called whenever the hovered day changes (null when the pointer leaves).
  final ValueChanged<DateTime?>? onHover;

  @override
  State<ActivityHeatmap> createState() => _ActivityHeatmapState();
}

class _ActivityHeatmapState extends State<ActivityHeatmap> {
  final _scroll = ScrollController();
  late DateTime _gridStart; // the Monday on/before start
  late int _cols;
  DateTime? _hover;

  @override
  void initState() {
    super.initState();
    _setup();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  void didUpdateWidget(ActivityHeatmap old) {
    super.didUpdateWidget(old);
    _setup();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _setup() {
    final s = dateOnly(widget.start);
    _gridStart = addDays(s, -(s.weekday - 1));
    _cols = daysBetween(_gridStart, widget.today) ~/ 7 + 1;
  }

  DateTime _dateAt(int col, int row) => addDays(_gridStart, col * 7 + row);

  /// Pointer position -> date. Over the month labels it resolves to that
  /// column's month, so hovering a label also highlights the month.
  DateTime? _hit(Offset p) {
    final col = (p.dx / _pitch).floor();
    if (col < 0 || col >= _cols || p.dy < 0) return null;
    final inLabels = p.dy < _labelH;
    final row = inLabels ? 3 : ((p.dy - _labelH) / _pitch).floor();
    if (row < 0 || row > 6) return null;
    var d = _dateAt(col, row);
    if (inLabels) {
      if (d.isAfter(widget.today)) d = widget.today;
      if (d.isBefore(widget.start)) d = widget.start;
      return d;
    }
    if (d.isAfter(widget.today) || d.isBefore(widget.start)) return null;
    return d;
  }

  void _setHover(DateTime? d) {
    if (d == _hover) return;
    setState(() => _hover = d);
    widget.onHover?.call(d);
  }

  @override
  Widget build(BuildContext context) {
    final width = _cols * _pitch + _rightPad;
    const height = _labelH + 7 * _pitch;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        width: 34,
        child: Column(children: [
          const SizedBox(height: _labelH),
          for (final label in _rowLabels)
            SizedBox(
              height: _pitch,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(label, style: const TextStyle(fontSize: 10, color: muted)),
              ),
            ),
        ]),
      ),
      Expanded(
        child: SingleChildScrollView(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          child: MouseRegion(
            onHover: (e) => _setHover(_hit(e.localPosition)),
            onExit: (_) => _setHover(null),
            child: GestureDetector(
              onTapDown: (d) => _setHover(_hit(d.localPosition)),
              child: CustomPaint(
                size: Size(width, height),
                painter: _HeatmapPainter(
                  scores: widget.scores,
                  gridStart: _gridStart,
                  start: widget.start,
                  today: widget.today,
                  cols: _cols,
                  color: widget.color,
                  hover: _hover,
                ),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _HeatmapPainter extends CustomPainter {
  _HeatmapPainter({
    required this.scores,
    required this.gridStart,
    required this.start,
    required this.today,
    required this.cols,
    required this.color,
    required this.hover,
  });

  final Map<DateTime, double> scores;
  final DateTime gridStart, start, today;
  final int cols;
  final Color color;
  final DateTime? hover;

  int _col(DateTime d) => daysBetween(gridStart, d) ~/ 7;

  /// Top-left corner of grid cell (c, r), on the pitch boundary (inside the gap).
  Offset _pt(int c, int r) => Offset(c * _pitch, _labelH + r * _pitch);

  Rect _cellRect(int c, int r) => Rect.fromLTWH(c * _pitch + _gap / 2, _labelH + r * _pitch + _gap / 2, _cell, _cell);

  @override
  void paint(Canvas canvas, Size size) {
    _paintCells(canvas);
    _paintMonthLabels(canvas);
    final h = hover;
    if (h != null) _paintMonthOutline(canvas, h);
    _paintMarkers(canvas, h);
  }

  void _paintCells(Canvas canvas) {
    final paint = Paint();
    for (var c = 0; c < cols; c++) {
      for (var r = 0; r < 7; r++) {
        final d = addDays(gridStart, c * 7 + r);
        if (d.isBefore(start) || d.isAfter(today)) continue;
        paint.color = heatColor(color, scores[d]);
        canvas.drawRRect(RRect.fromRectAndRadius(_cellRect(c, r), const Radius.circular(3)), paint);
      }
    }
  }

  void _paintMonthLabels(Canvas canvas) {
    var m = DateTime(start.year, start.month, 1);
    while (!m.isAfter(today)) {
      final first = m.isBefore(start) ? start : m;
      final isJan = m.month == 1;
      final label = isJan ? '${m.year}' : monthShort[m.month - 1].toUpperCase();
      final active = hover != null && hover!.year == m.year && hover!.month == m.month;
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
            letterSpacing: 0.6,
            color: active ? ink : muted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(_col(first) * _pitch, 8));
      m = DateTime(m.year, m.month + 1, 1);
    }
  }

  /// Dashed, stepped outline hugging every visible cell of the hovered month.
  void _paintMonthOutline(Canvas canvas, DateTime h) {
    final monthFirst = DateTime(h.year, h.month, 1);
    final monthLast = DateTime(h.year, h.month + 1, 0);
    final a = monthFirst.isBefore(start) ? start : monthFirst;
    final b = monthLast.isAfter(today) ? today : monthLast;
    final c1 = _col(a), r1 = a.weekday - 1;
    final c2 = _col(b), r2 = b.weekday - 1;

    final path = Path();
    if (c1 == c2) {
      path.addRect(Rect.fromPoints(_pt(c1, r1), _pt(c1 + 1, r2 + 1)));
    } else {
      final p = _pt(c1, r1);
      path.moveTo(p.dx, p.dy);
      for (final q in [
        _pt(c1 + 1, r1),
        _pt(c1 + 1, 0),
        _pt(c2 + 1, 0),
        _pt(c2 + 1, r2 + 1),
        _pt(c2, r2 + 1),
        _pt(c2, 7),
        _pt(c1, 7),
      ]) {
        path.lineTo(q.dx, q.dy);
      }
      path.close();
    }

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = ink;
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        canvas.drawPath(metric.extractPath(dist, math.min(dist + 5, metric.length)), stroke);
        dist += 9; // 5 dash + 4 gap
      }
    }
  }

  /// Solid ring on today's cell, and on the hovered cell.
  void _paintMarkers(Canvas canvas, DateTime? h) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = ink;
    void ring(DateTime d) {
      final r = RRect.fromRectAndRadius(_cellRect(_col(d), d.weekday - 1).inflate(1.5), const Radius.circular(4));
      canvas.drawRRect(r, stroke);
    }

    ring(today);
    if (h != null && h != today) ring(h);
  }

  @override
  bool shouldRepaint(_HeatmapPainter old) =>
      old.hover != hover ||
      old.color != color ||
      old.cols != cols ||
      !identical(old.scores, scores) ||
      old.today != today ||
      old.start != start;
}
