import 'package:flutter/foundation.dart';

/// Shared month selection for the Dashboard and Insights screens.
/// A null value means the user selected "All Time".
class DashboardMonthSelection {
  DashboardMonthSelection._();

  static final ValueNotifier<String?> selectedMonth = ValueNotifier(null);

  // This prevents Dashboard from replacing the user's "All Time" choice
  // with the newest month after the user navigates away and returns.
  static bool hasInitialised = false;
}
