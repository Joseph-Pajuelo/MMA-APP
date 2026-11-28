import 'package:material_ui/material_ui.dart';

class Responsive {
  Responsive._();

  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;

  static bool isCompact(double width) => width < 380;
  static bool isMobile(double width) => width < 680;
  static bool isTablet(double width) => width >= 680 && width < 1040;
  static bool isDesktop(double width) => width >= 1040;
  static bool useRail(double width) => width >= 840;

  static double horizontalPadding(double width) {
    if (width < 380) return 12;
    if (width < 760) return 16;
    return 24;
  }

  static double contentMaxWidth(double width, {double maxDesktop = 1100}) {
    if (width < 680) return double.infinity;
    if (width < 1040) return 960;
    return maxDesktop;
  }
}
