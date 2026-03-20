class DashboardHomeData {
  const DashboardHomeData({
    required this.designationTitle,
    required this.designationSubtitle,
    required this.metrics,
    required this.recentActivity,
  });

  final String designationTitle;
  final String designationSubtitle;
  final List<DashboardMetricItem> metrics;
  final List<DashboardActivityItem> recentActivity;
}

class DashboardMetricItem {
  const DashboardMetricItem({
    required this.label,
    required this.value,
    required this.helper,
  });

  final String label;
  final String value;
  final String helper;
}

class DashboardActivityItem {
  const DashboardActivityItem({
    required this.title,
    required this.subtitle,
    required this.timestamp,
  });

  final String title;
  final String subtitle;
  final DateTime timestamp;
}
