import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'theme.dart';

/// Unified, dependency-free vector icon family for My Muslim Life.
/// Rendered on a 24×24 viewBox with consistent rounded stroke geometry.
/// Directional icons mirror automatically in RTL contexts.
enum LifeIconId {
  accountCircle,
  add,
  air,
  alarm,
  arrowDownward,
  arrowForward,
  arrowUpward,
  autoAwesomeMotion,
  bedtime,
  block,
  calendarMonth,
  calendarToday,
  check,
  checkCircle,
  checkCircleFilled,
  checklist,
  chevronLeft,
  chevronRight,
  childCare,
  copy,
  darkMode,
  dashboardCustomize,
  dateRange,
  delete,
  download,
  edit,
  editCalendar,
  editNote,
  error,
  event,
  eventAvailable,
  expandMore,
  explore,
  filterList,
  flightLand,
  flightTakeoff,
  grass,
  groupAdd,
  groups,
  healthAndSafety,
  help,
  history,
  hourglassEmpty,
  inbox,
  info,
  key,
  language,
  list,
  listAlt,
  localFlorist,
  locationCity,
  locationOn,
  lock,
  login,
  logout,
  mail,
  menuBook,
  mosque,
  myLocation,
  nightlight,
  nightsStay,
  notificationsActive,
  notificationsOff,
  notificationsPaused,
  openInNew,
  people,
  person,
  publicGlobe,
  pushPin,
  refresh,
  remove,
  removeCircle,
  report,
  saveAlt,
  schedule,
  search,
  searchOff,
  settings,
  share,
  shield,
  spa,
  stopCircle,
  swapHoriz,
  timelapse,
  timer,
  touchApp,
  tune,
  undo,
  volumeUp,
  wbCloudy,
  wbSunny,
  wbTwilight,
  widgets,
  workspacePremium,
  close,
}

/// Renders a [LifeIconId] with a crisp 24×24 stroke vector painter.
class LifeIcon extends StatelessWidget {
  const LifeIcon(
    this.id, {
    super.key,
    this.size = 24,
    this.color,
    this.strokeWidth = 1.75,
    this.semanticLabel,
  });

  final LifeIconId id;
  final double size;
  final Color? color;
  final double strokeWidth;
  final String? semanticLabel;

  bool get _directional => switch (id) {
    LifeIconId.chevronLeft ||
    LifeIconId.chevronRight ||
    LifeIconId.arrowForward ||
    LifeIconId.undo ||
    LifeIconId.login ||
    LifeIconId.logout => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? LifeTheme.of(context).palette.onSurface;
    final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
    Widget art = CustomPaint(
      size: Size.square(size),
      painter: _LifeIconPainter(
        id: id,
        color: resolved,
        strokeWidth: strokeWidth,
      ),
    );
    if (_directional && rtl) {
      art = Transform.flip(flipX: true, child: art);
    }
    if (semanticLabel != null) {
      return Semantics(label: semanticLabel, image: true, child: art);
    }
    return ExcludeSemantics(child: art);
  }
}

class _LifeIconPainter extends CustomPainter {
  const _LifeIconPainter({
    required this.id,
    required this.color,
    required this.strokeWidth,
  });

  final LifeIconId id;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24;
    final sy = size.height / 24;
    canvas.save();
    canvas.scale(sx, sy);

    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    void line(double x1, double y1, double x2, double y2) =>
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), p);
    void circle(double cx, double cy, double r, [bool filled = false]) =>
        canvas.drawCircle(Offset(cx, cy), r, filled ? fill : p);
    void rrect(double l, double t, double w, double h, double r) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(l, t, w, h),
            Radius.circular(r),
          ),
          p,
        );
    void path(Path pt, [bool filled = false]) =>
        canvas.drawPath(pt, filled ? fill : p);

    switch (id) {
      case LifeIconId.add:
        line(12, 5, 12, 19);
        line(5, 12, 19, 12);
      case LifeIconId.remove:
        line(5, 12, 19, 12);
      case LifeIconId.close:
        line(6, 6, 18, 18);
        line(18, 6, 6, 18);
      case LifeIconId.check:
        path(
          Path()
            ..moveTo(5, 12.5)
            ..lineTo(10, 17.5)
            ..lineTo(19, 7.5),
        );
      case LifeIconId.checkCircle:
        circle(12, 12, 9);
        path(
          Path()
            ..moveTo(8.5, 12.5)
            ..lineTo(11, 15)
            ..lineTo(16, 9.5),
        );
      case LifeIconId.checkCircleFilled:
        circle(12, 12, 9, true);
        final checkP = Paint()
          ..color = const Color(0xfffaf7f2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        canvas.drawPath(
          Path()
            ..moveTo(8.5, 12.5)
            ..lineTo(11, 15)
            ..lineTo(16, 9.5),
          checkP,
        );
      case LifeIconId.removeCircle:
        circle(12, 12, 9);
        line(8, 12, 16, 12);
      case LifeIconId.chevronLeft:
        path(
          Path()
            ..moveTo(15, 6)
            ..lineTo(9, 12)
            ..lineTo(15, 18),
        );
      case LifeIconId.chevronRight:
        path(
          Path()
            ..moveTo(9, 6)
            ..lineTo(15, 12)
            ..lineTo(9, 18),
        );
      case LifeIconId.expandMore:
        path(
          Path()
            ..moveTo(6, 9)
            ..lineTo(12, 15)
            ..lineTo(18, 9),
        );
      case LifeIconId.arrowUpward:
        line(12, 19, 12, 5);
        path(
          Path()
            ..moveTo(6, 11)
            ..lineTo(12, 5)
            ..lineTo(18, 11),
        );
      case LifeIconId.arrowDownward:
        line(12, 5, 12, 19);
        path(
          Path()
            ..moveTo(6, 13)
            ..lineTo(12, 19)
            ..lineTo(18, 13),
        );
      case LifeIconId.arrowForward:
        line(5, 12, 19, 12);
        path(
          Path()
            ..moveTo(13, 6)
            ..lineTo(19, 12)
            ..lineTo(13, 18),
        );
      case LifeIconId.undo:
        path(
          Path()
            ..moveTo(9, 14)
            ..lineTo(4, 9)
            ..lineTo(9, 4),
        );
        canvas.drawArc(
          const Rect.fromLTWH(4, 9, 15, 11),
          -math.pi / 2,
          math.pi,
          false,
          p,
        );
      case LifeIconId.refresh:
        canvas.drawArc(const Rect.fromLTWH(4, 4, 16, 16), -0.4, 5.1, false, p);
        path(
          Path()
            ..moveTo(16.5, 4)
            ..lineTo(20, 7.5)
            ..lineTo(15.5, 8.5),
        );
      case LifeIconId.person:
        circle(12, 8, 3.8);
        canvas.drawArc(
          const Rect.fromLTWH(5, 14, 14, 12),
          math.pi,
          math.pi,
          false,
          p,
        );
      case LifeIconId.accountCircle:
        circle(12, 12, 9.5);
        circle(12, 9.5, 3);
        canvas.drawArc(
          const Rect.fromLTWH(6.5, 14.5, 11, 8),
          math.pi + 0.3,
          math.pi - 0.6,
          false,
          p,
        );
      case LifeIconId.people:
      case LifeIconId.groups:
        circle(9.5, 8.5, 3.2);
        canvas.drawArc(
          const Rect.fromLTWH(3.5, 14, 12, 10),
          math.pi,
          math.pi,
          false,
          p,
        );
        canvas.drawArc(
          const Rect.fromLTWH(13, 6, 5.5, 5.5),
          -1.1,
          2.2,
          false,
          p,
        );
        canvas.drawArc(
          const Rect.fromLTWH(12, 14, 8.5, 9),
          -1.4,
          1.4,
          false,
          p,
        );
      case LifeIconId.groupAdd:
        circle(9, 8.5, 3);
        canvas.drawArc(
          const Rect.fromLTWH(3, 14, 12, 10),
          math.pi,
          math.pi,
          false,
          p,
        );
        line(18.5, 9, 18.5, 15);
        line(15.5, 12, 21.5, 12);
      case LifeIconId.childCare:
        circle(12, 12, 8.5);
        circle(9, 11, 1, true);
        circle(15, 11, 1, true);
        canvas.drawArc(
          const Rect.fromLTWH(8.5, 12.5, 7, 4.5),
          0.2,
          math.pi - 0.4,
          false,
          p,
        );
        canvas.drawArc(
          const Rect.fromLTWH(10, 3, 4, 3),
          math.pi,
          math.pi,
          false,
          p,
        );
      case LifeIconId.lock:
        rrect(5, 11, 14, 9.5, 2.5);
        canvas.drawArc(
          const Rect.fromLTWH(8, 4, 8, 12),
          math.pi,
          math.pi,
          false,
          p,
        );
        circle(12, 15.8, 1.2, true);
      case LifeIconId.key:
        circle(8.5, 12, 4);
        line(12.5, 12, 21, 12);
        line(18, 12, 18, 15.5);
        line(21, 12, 21, 15);
      case LifeIconId.shield:
        path(
          Path()
            ..moveTo(12, 3)
            ..lineTo(19.5, 6)
            ..lineTo(19.5, 11.5)
            ..quadraticBezierTo(19.5, 17.5, 12, 21)
            ..quadraticBezierTo(4.5, 17.5, 4.5, 11.5)
            ..lineTo(4.5, 6)
            ..close(),
        );
      case LifeIconId.healthAndSafety:
        path(
          Path()
            ..moveTo(12, 3)
            ..lineTo(19.5, 6)
            ..lineTo(19.5, 11.5)
            ..quadraticBezierTo(19.5, 17.5, 12, 21)
            ..quadraticBezierTo(4.5, 17.5, 4.5, 11.5)
            ..lineTo(4.5, 6)
            ..close(),
        );
        line(12, 9, 12, 15);
        line(9, 12, 15, 12);
      case LifeIconId.mosque:
        path(
          Path()
            ..moveTo(6, 20)
            ..lineTo(6, 12)
            ..quadraticBezierTo(6, 7.5, 12, 4.5)
            ..quadraticBezierTo(18, 7.5, 18, 12)
            ..lineTo(18, 20)
            ..close(),
        );
        line(3, 20, 21, 20);
        path(
          Path()
            ..moveTo(10, 20)
            ..lineTo(10, 16)
            ..quadraticBezierTo(10, 13.5, 12, 13.5)
            ..quadraticBezierTo(14, 13.5, 14, 16)
            ..lineTo(14, 20),
        );
        line(12, 2.5, 12, 4.5);
      case LifeIconId.calendarToday:
      case LifeIconId.event:
        rrect(3.5, 5.5, 17, 15, 3);
        line(8, 3, 8, 7);
        line(16, 3, 16, 7);
        line(3.5, 10, 20.5, 10);
      case LifeIconId.calendarMonth:
      case LifeIconId.dateRange:
        rrect(3.5, 5.5, 17, 15, 3);
        line(8, 3, 8, 7);
        line(16, 3, 16, 7);
        line(3.5, 10, 20.5, 10);
        circle(8.5, 14, 0.9, true);
        circle(12, 14, 0.9, true);
        circle(15.5, 14, 0.9, true);
        circle(8.5, 17.2, 0.9, true);
        circle(12, 17.2, 0.9, true);
      case LifeIconId.eventAvailable:
        rrect(3.5, 5.5, 17, 15, 3);
        line(8, 3, 8, 7);
        line(16, 3, 16, 7);
        line(3.5, 10, 20.5, 10);
        path(
          Path()
            ..moveTo(9, 15)
            ..lineTo(11, 17)
            ..lineTo(15.5, 12.5),
        );
      case LifeIconId.editCalendar:
        rrect(3.5, 5.5, 17, 15, 3);
        line(8, 3, 8, 7);
        line(16, 3, 16, 7);
        line(3.5, 10, 20.5, 10);
        path(
          Path()
            ..moveTo(11, 17.5)
            ..lineTo(15.5, 13)
            ..lineTo(17, 14.5)
            ..lineTo(12.5, 19)
            ..close(),
        );
      case LifeIconId.edit:
        path(
          Path()
            ..moveTo(4, 20)
            ..lineTo(8, 19)
            ..lineTo(18.5, 8.5)
            ..lineTo(15.5, 5.5)
            ..lineTo(5, 16)
            ..close(),
        );
        line(13.5, 7.5, 16.5, 10.5);
      case LifeIconId.editNote:
        line(4, 7, 14, 7);
        line(4, 12, 12, 12);
        line(4, 17, 9, 17);
        path(
          Path()
            ..moveTo(13, 19)
            ..lineTo(19, 13)
            ..lineTo(20.5, 14.5)
            ..lineTo(14.5, 20.5)
            ..close(),
        );
      case LifeIconId.delete:
        line(4, 7, 20, 7);
        line(9, 7, 9, 4.5);
        line(9, 4.5, 15, 4.5);
        line(15, 4.5, 15, 7);
        path(
          Path()
            ..moveTo(6.5, 7)
            ..lineTo(7.5, 20)
            ..lineTo(16.5, 20)
            ..lineTo(17.5, 7),
        );
        line(10.5, 11, 10.5, 16.5);
        line(13.5, 11, 13.5, 16.5);
      case LifeIconId.list:
        line(9, 7, 20, 7);
        line(9, 12, 20, 12);
        line(9, 17, 20, 17);
        circle(5, 7, 1, true);
        circle(5, 12, 1, true);
        circle(5, 17, 1, true);
      case LifeIconId.listAlt:
        rrect(4, 4, 16, 16, 2.5);
        line(10, 8.5, 16.5, 8.5);
        line(10, 12, 16.5, 12);
        line(10, 15.5, 16.5, 15.5);
        circle(7.5, 8.5, 0.8, true);
        circle(7.5, 12, 0.8, true);
        circle(7.5, 15.5, 0.8, true);
      case LifeIconId.checklist:
        path(
          Path()
            ..moveTo(4, 7.5)
            ..lineTo(5.8, 9.3)
            ..lineTo(8.5, 6),
        );
        line(11, 7.5, 20, 7.5);
        path(
          Path()
            ..moveTo(4, 13)
            ..lineTo(5.8, 14.8)
            ..lineTo(8.5, 11.5),
        );
        line(11, 13, 20, 13);
        line(11, 18.5, 20, 18.5);
        circle(6, 18.5, 1, true);
      case LifeIconId.search:
        circle(11, 11, 6.5);
        line(16, 16, 20, 20);
      case LifeIconId.searchOff:
        circle(11, 11, 6.5);
        line(16, 16, 20, 20);
        line(4, 4, 20, 20);
      case LifeIconId.wbSunny:
        circle(12, 12, 4);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          line(
            12 + math.cos(a) * 6.8,
            12 + math.sin(a) * 6.8,
            12 + math.cos(a) * 9.3,
            12 + math.sin(a) * 9.3,
          );
        }
      case LifeIconId.wbTwilight:
        canvas.drawArc(
          const Rect.fromLTWH(6.5, 10, 11, 11),
          math.pi,
          math.pi,
          false,
          p,
        );
        for (var i = 0; i < 5; i++) {
          final a = math.pi + i * math.pi / 4;
          line(
            12 + math.cos(a) * 7.8,
            15.5 + math.sin(a) * 7.8,
            12 + math.cos(a) * 10,
            15.5 + math.sin(a) * 10,
          );
        }
        line(3, 16, 21, 16);
        line(7, 19.5, 17, 19.5);
      case LifeIconId.wbCloudy:
        path(
          Path()
            ..moveTo(6.5, 17.5)
            ..lineTo(17.5, 17.5)
            ..quadraticBezierTo(20.5, 17.5, 20.5, 14.5)
            ..quadraticBezierTo(20.5, 11.7, 17.5, 11.5)
            ..quadraticBezierTo(16.8, 7, 12.2, 7)
            ..quadraticBezierTo(8.5, 7, 7.2, 10.6)
            ..quadraticBezierTo(4, 11, 4, 14.3)
            ..quadraticBezierTo(4, 17.5, 6.5, 17.5),
        );
      case LifeIconId.nightsStay:
      case LifeIconId.nightlight:
      case LifeIconId.darkMode:
      case LifeIconId.bedtime:
        path(
          Path()
            ..moveTo(15.5, 4.5)
            ..quadraticBezierTo(9.5, 6, 9.5, 12)
            ..quadraticBezierTo(9.5, 18, 15.5, 19.5)
            ..quadraticBezierTo(6, 20.5, 5, 12)
            ..quadraticBezierTo(6, 3.5, 15.5, 4.5),
        );
        if (id == LifeIconId.bedtime) {
          line(15.5, 6, 19, 6);
          line(19, 6, 15.5, 9.5);
          line(15.5, 9.5, 19, 9.5);
        } else if (id == LifeIconId.nightsStay) {
          circle(17.5, 7, 1, true);
          circle(19.5, 11, 0.8, true);
        }
      case LifeIconId.explore:
        circle(12, 12, 9.2);
        path(
          Path()
            ..moveTo(15.8, 8.2)
            ..lineTo(13.8, 13.8)
            ..lineTo(8.2, 15.8)
            ..lineTo(10.2, 10.2)
            ..close(),
        );
      case LifeIconId.locationOn:
        path(
          Path()
            ..moveTo(12, 21)
            ..quadraticBezierTo(18.5, 14.5, 18.5, 10)
            ..quadraticBezierTo(18.5, 4, 12, 4)
            ..quadraticBezierTo(5.5, 4, 5.5, 10)
            ..quadraticBezierTo(5.5, 14.5, 12, 21)
            ..close(),
        );
        circle(12, 10, 2.5);
      case LifeIconId.myLocation:
        circle(12, 12, 6.5);
        circle(12, 12, 2, true);
        line(12, 2.5, 12, 5.5);
        line(12, 18.5, 12, 21.5);
        line(2.5, 12, 5.5, 12);
        line(18.5, 12, 21.5, 12);
      case LifeIconId.locationCity:
        path(
          Path()
            ..moveTo(4, 20)
            ..lineTo(4, 9)
            ..lineTo(10, 9)
            ..lineTo(10, 20),
        );
        path(
          Path()
            ..moveTo(10, 20)
            ..lineTo(10, 5)
            ..lineTo(16, 5)
            ..lineTo(16, 20),
        );
        path(
          Path()
            ..moveTo(16, 20)
            ..lineTo(16, 12)
            ..lineTo(20, 12)
            ..lineTo(20, 20),
        );
        line(3, 20, 21, 20);
      case LifeIconId.publicGlobe:
        circle(12, 12, 9);
        line(3, 12, 21, 12);
        canvas.drawOval(const Rect.fromLTWH(8.5, 3, 7, 18), p);
      case LifeIconId.language:
        circle(12, 12, 9);
        line(3.5, 9, 20.5, 9);
        line(3.5, 15, 20.5, 15);
        canvas.drawOval(const Rect.fromLTWH(8.5, 3, 7, 18), p);
      case LifeIconId.schedule:
        circle(12, 12, 9);
        line(12, 7.5, 12, 12);
        line(12, 12, 15.5, 14);
      case LifeIconId.timer:
      case LifeIconId.timelapse:
        circle(12, 13.5, 7.5);
        line(9.5, 3.5, 14.5, 3.5);
        line(12, 3.5, 12, 6);
        line(12, 13.5, 15, 10.5);
      case LifeIconId.alarm:
        circle(12, 13, 7.5);
        line(5, 5.5, 8, 3.5);
        line(19, 5.5, 16, 3.5);
        line(12, 9.5, 12, 13);
        line(12, 13, 14.8, 14.5);
      case LifeIconId.history:
        canvas.drawArc(const Rect.fromLTWH(4, 4, 16, 16), -2.4, 5.2, false, p);
        path(
          Path()
            ..moveTo(4, 5.5)
            ..lineTo(4.5, 9.5)
            ..lineTo(8.5, 9),
        );
        line(12, 8, 12, 12);
        line(12, 12, 15, 14);
      case LifeIconId.hourglassEmpty:
        path(
          Path()
            ..moveTo(6.5, 4)
            ..lineTo(17.5, 4)
            ..lineTo(12, 12)
            ..lineTo(17.5, 20)
            ..lineTo(6.5, 20)
            ..lineTo(12, 12)
            ..close(),
        );
      case LifeIconId.notificationsActive:
        path(
          Path()
            ..moveTo(6.5, 17)
            ..lineTo(6.5, 11)
            ..quadraticBezierTo(6.5, 6, 12, 6)
            ..quadraticBezierTo(17.5, 6, 17.5, 11)
            ..lineTo(17.5, 17)
            ..close(),
        );
        line(4.5, 17, 19.5, 17);
        canvas.drawArc(const Rect.fromLTWH(10, 17, 4, 3), 0, math.pi, false, p);
        line(12, 3.5, 12, 6);
      case LifeIconId.notificationsOff:
        path(
          Path()
            ..moveTo(6.5, 17)
            ..lineTo(6.5, 11)
            ..quadraticBezierTo(6.5, 6, 12, 6)
            ..quadraticBezierTo(17.5, 6, 17.5, 11)
            ..lineTo(17.5, 17)
            ..close(),
        );
        line(4.5, 17, 19.5, 17);
        line(4, 4, 20, 20);
      case LifeIconId.notificationsPaused:
        path(
          Path()
            ..moveTo(6.5, 17)
            ..lineTo(6.5, 11)
            ..quadraticBezierTo(6.5, 6, 12, 6)
            ..quadraticBezierTo(17.5, 6, 17.5, 11)
            ..lineTo(17.5, 17)
            ..close(),
        );
        line(4.5, 17, 19.5, 17);
        line(10, 10, 14, 10);
        line(14, 10, 10, 14);
        line(10, 14, 14, 14);
      case LifeIconId.volumeUp:
        path(
          Path()
            ..moveTo(4, 9.5)
            ..lineTo(8, 9.5)
            ..lineTo(13, 5.5)
            ..lineTo(13, 18.5)
            ..lineTo(8, 14.5)
            ..lineTo(4, 14.5)
            ..close(),
        );
        canvas.drawArc(const Rect.fromLTWH(12, 8.5, 5.5, 7), -1, 2, false, p);
        canvas.drawArc(const Rect.fromLTWH(14, 6, 6.5, 12), -1, 2, false, p);
      case LifeIconId.settings:
        circle(12, 12, 3.2);
        circle(12, 12, 7.2);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          line(
            12 + math.cos(a) * 7.2,
            12 + math.sin(a) * 7.2,
            12 + math.cos(a) * 9.8,
            12 + math.sin(a) * 9.8,
          );
        }
      case LifeIconId.tune:
        line(4, 7, 10, 7);
        line(14, 7, 20, 7);
        circle(12, 7, 2);
        line(4, 12, 6, 12);
        line(10, 12, 20, 12);
        circle(8, 12, 2);
        line(4, 17, 14, 17);
        line(18, 17, 20, 17);
        circle(16, 17, 2);
      case LifeIconId.filterList:
        line(4, 7, 20, 7);
        line(7, 12, 17, 12);
        line(10, 17, 14, 17);
      case LifeIconId.widgets:
      case LifeIconId.dashboardCustomize:
        for (final x in [4.0, 13.5]) {
          for (final y in [4.0, 13.5]) {
            rrect(x, y, 6.5, 6.5, 2);
          }
        }
      case LifeIconId.autoAwesomeMotion:
        rrect(8, 8, 12, 12, 2.5);
        path(
          Path()
            ..moveTo(16, 8)
            ..lineTo(16, 5.5)
            ..quadraticBezierTo(16, 4, 14.5, 4)
            ..lineTo(5.5, 4)
            ..quadraticBezierTo(4, 4, 4, 5.5)
            ..lineTo(4, 14.5)
            ..quadraticBezierTo(4, 16, 5.5, 16)
            ..lineTo(8, 16),
        );
      case LifeIconId.info:
        circle(12, 12, 9);
        circle(12, 8.2, 0.9, true);
        line(12, 11.2, 12, 16.5);
      case LifeIconId.help:
        circle(12, 12, 9);
        canvas.drawArc(
          const Rect.fromLTWH(9.5, 7.5, 5, 4.5),
          math.pi,
          math.pi * 1.4,
          false,
          p,
        );
        line(12, 12, 12, 13.5);
        circle(12, 16.5, 0.9, true);
      case LifeIconId.error:
      case LifeIconId.report:
        circle(12, 12, 9);
        line(12, 7.5, 12, 13);
        circle(12, 16.2, 0.9, true);
      case LifeIconId.block:
        circle(12, 12, 9);
        line(5.8, 5.8, 18.2, 18.2);
      case LifeIconId.stopCircle:
        circle(12, 12, 9);
        rrect(9, 9, 6, 6, 1);
      case LifeIconId.share:
        circle(17, 6, 2.3);
        circle(7, 12, 2.3);
        circle(17, 18, 2.3);
        line(9.1, 10.9, 14.9, 7.1);
        line(9.1, 13.1, 14.9, 16.9);
      case LifeIconId.copy:
        rrect(9, 9, 10.5, 11, 2);
        path(
          Path()
            ..moveTo(15, 9)
            ..lineTo(15, 6)
            ..quadraticBezierTo(15, 4.5, 13.5, 4.5)
            ..lineTo(6, 4.5)
            ..quadraticBezierTo(4.5, 4.5, 4.5, 6)
            ..lineTo(4.5, 14.5)
            ..quadraticBezierTo(4.5, 16, 6, 16)
            ..lineTo(9, 16),
        );
      case LifeIconId.download:
      case LifeIconId.saveAlt:
        line(12, 4.5, 12, 15);
        path(
          Path()
            ..moveTo(7.5, 10.5)
            ..lineTo(12, 15)
            ..lineTo(16.5, 10.5),
        );
        path(
          Path()
            ..moveTo(4.5, 16.5)
            ..lineTo(4.5, 19.5)
            ..lineTo(19.5, 19.5)
            ..lineTo(19.5, 16.5),
        );
      case LifeIconId.openInNew:
        path(
          Path()
            ..moveTo(10, 5.5)
            ..lineTo(5.5, 5.5)
            ..lineTo(5.5, 18.5)
            ..lineTo(18.5, 18.5)
            ..lineTo(18.5, 14),
        );
        line(13, 5.5, 19, 5.5);
        line(19, 5.5, 19, 11.5);
        line(11, 13, 19, 5.5);
      case LifeIconId.mail:
        rrect(3.5, 6, 17, 12, 2.5);
        path(
          Path()
            ..moveTo(4, 7)
            ..lineTo(12, 13)
            ..lineTo(20, 7),
        );
      case LifeIconId.inbox:
        path(
          Path()
            ..moveTo(4, 13)
            ..lineTo(6.5, 5.5)
            ..lineTo(17.5, 5.5)
            ..lineTo(20, 13)
            ..lineTo(20, 19)
            ..lineTo(4, 19)
            ..close(),
        );
        path(
          Path()
            ..moveTo(4, 13)
            ..lineTo(8.5, 13)
            ..lineTo(10, 15.5)
            ..lineTo(14, 15.5)
            ..lineTo(15.5, 13)
            ..lineTo(20, 13),
        );
      case LifeIconId.login:
        path(
          Path()
            ..moveTo(14, 5)
            ..lineTo(19, 5)
            ..lineTo(19, 19)
            ..lineTo(14, 19),
        );
        line(4, 12, 14, 12);
        path(
          Path()
            ..moveTo(10, 8)
            ..lineTo(14, 12)
            ..lineTo(10, 16),
        );
      case LifeIconId.logout:
        path(
          Path()
            ..moveTo(10, 5)
            ..lineTo(5, 5)
            ..lineTo(5, 19)
            ..lineTo(10, 19),
        );
        line(10, 12, 20, 12);
        path(
          Path()
            ..moveTo(16, 8)
            ..lineTo(20, 12)
            ..lineTo(16, 16),
        );
      case LifeIconId.swapHoriz:
        line(5, 9, 19, 9);
        path(
          Path()
            ..moveTo(15.5, 5.5)
            ..lineTo(19, 9)
            ..lineTo(15.5, 12.5),
        );
        line(19, 15, 5, 15);
        path(
          Path()
            ..moveTo(8.5, 11.5)
            ..lineTo(5, 15)
            ..lineTo(8.5, 18.5),
        );
      case LifeIconId.pushPin:
        path(
          Path()
            ..moveTo(9, 4.5)
            ..lineTo(15, 4.5)
            ..lineTo(14, 10.5)
            ..lineTo(17.5, 13.5)
            ..lineTo(6.5, 13.5)
            ..lineTo(10, 10.5)
            ..close(),
        );
        line(12, 13.5, 12, 20);
      case LifeIconId.menuBook:
        path(
          Path()
            ..moveTo(12, 7)
            ..quadraticBezierTo(8, 4.5, 3.5, 6)
            ..lineTo(3.5, 18)
            ..quadraticBezierTo(8, 16.5, 12, 19),
        );
        path(
          Path()
            ..moveTo(12, 7)
            ..quadraticBezierTo(16, 4.5, 20.5, 6)
            ..lineTo(20.5, 18)
            ..quadraticBezierTo(16, 16.5, 12, 19),
        );
        line(12, 7, 12, 19);
      case LifeIconId.flightTakeoff:
        line(4, 19, 20, 19);
        path(
          Path()
            ..moveTo(4.5, 14)
            ..lineTo(19, 8.5)
            ..lineTo(20.5, 10)
            ..lineTo(10, 15.5)
            ..close(),
        );
        path(
          Path()
            ..moveTo(9, 11.5)
            ..lineTo(6.5, 7)
            ..lineTo(8.5, 6.5)
            ..lineTo(12.5, 10.2),
        );
      case LifeIconId.flightLand:
        line(4, 19, 20, 19);
        path(
          Path()
            ..moveTo(4.5, 9)
            ..lineTo(19, 14.5)
            ..lineTo(18, 16.5)
            ..lineTo(5, 11)
            ..close(),
        );
        path(
          Path()
            ..moveTo(11, 11)
            ..lineTo(13, 6.5)
            ..lineTo(15, 7.2)
            ..lineTo(14, 12.2),
        );
      case LifeIconId.touchApp:
        circle(12, 8.5, 3.5);
        path(
          Path()
            ..moveTo(12, 8.5)
            ..lineTo(12, 18.5),
        );
        canvas.drawArc(
          const Rect.fromLTWH(8.5, 14, 7, 6),
          0,
          math.pi,
          false,
          p,
        );
      case LifeIconId.spa:
      case LifeIconId.localFlorist:
      case LifeIconId.grass:
        path(
          Path()
            ..moveTo(12, 20)
            ..lineTo(12, 11),
        );
        path(
          Path()
            ..moveTo(12, 14)
            ..quadraticBezierTo(6, 14, 5, 7)
            ..quadraticBezierTo(11, 7, 12, 14),
        );
        path(
          Path()
            ..moveTo(12, 14)
            ..quadraticBezierTo(18, 14, 19, 7)
            ..quadraticBezierTo(13, 7, 12, 14),
        );
      case LifeIconId.air:
        path(
          Path()
            ..moveTo(3, 9)
            ..lineTo(16, 9)
            ..quadraticBezierTo(19, 9, 19, 6.5)
            ..quadraticBezierTo(19, 4.5, 16.5, 4.5),
        );
        path(
          Path()
            ..moveTo(3, 13)
            ..lineTo(18.5, 13)
            ..quadraticBezierTo(21, 13, 21, 15.5)
            ..quadraticBezierTo(21, 17.5, 18.5, 17.5),
        );
        line(3, 17, 13, 17);
      case LifeIconId.workspacePremium:
        circle(12, 9.5, 5.5);
        path(
          Path()
            ..moveTo(8.5, 14)
            ..lineTo(7, 20.5)
            ..lineTo(12, 18)
            ..lineTo(17, 20.5)
            ..lineTo(15.5, 14),
        );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_LifeIconPainter old) =>
      old.id != id || old.color != color || old.strokeWidth != strokeWidth;
}
