import 'package:material_ui/material_ui.dart';

import '../../features/analytics/presentation/analytics_screen.dart';
import '../../features/billing/presentation/billing_screen.dart';
import '../../features/catalog/presentation/catalog_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/orders/presentation/new_order_screen.dart';
import '../../features/orders/presentation/pending_samples_screen.dart';
import '../../features/patients/presentation/patients_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/results/presentation/results_entry_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/verification/presentation/verification_screen.dart';

enum AppSection {
  workspace('Workspace'),
  reception('Reception'),
  laboratory('Laboratory'),
  business('Business'),
  system('System');

  const AppSection(this.label);

  final String label;
}

/// Every primary destination. The sidebar and the router both read this list
/// so a new screen cannot be added to one and forgotten in the other.
enum AppRoute {
  dashboard(
    path: '/dashboard',
    label: 'Dashboard',
    summary: "Today's laboratory at a glance",
    icon: Icons.space_dashboard_outlined,
    selectedIcon: Icons.space_dashboard,
    section: AppSection.workspace,
  ),
  patients(
    path: '/patients',
    label: 'Patients',
    summary: 'Registry, search, and visit history',
    icon: Icons.people_alt_outlined,
    selectedIcon: Icons.people_alt,
    section: AppSection.reception,
  ),
  newOrder(
    path: '/orders/new',
    label: 'New Order',
    summary: 'Book tests, price the visit, print a label',
    icon: Icons.note_add_outlined,
    selectedIcon: Icons.note_add,
    section: AppSection.reception,
  ),
  pendingSamples(
    path: '/samples',
    label: 'Pending Samples',
    summary: 'Specimens waiting on the bench',
    icon: Icons.science_outlined,
    selectedIcon: Icons.science,
    section: AppSection.laboratory,
  ),
  results(
    path: '/results',
    label: 'Results Entry',
    summary: 'Enter values against reference ranges',
    icon: Icons.edit_note_outlined,
    selectedIcon: Icons.edit_note,
    section: AppSection.laboratory,
  ),
  verification(
    path: '/verification',
    label: 'Verification',
    summary: 'Pathologist review before a report is released',
    icon: Icons.verified_outlined,
    selectedIcon: Icons.verified,
    section: AppSection.laboratory,
  ),
  reports(
    path: '/reports',
    label: 'Reports',
    summary: 'Preview, print, and save laboratory reports',
    icon: Icons.picture_as_pdf_outlined,
    selectedIcon: Icons.picture_as_pdf,
    section: AppSection.business,
  ),
  billing(
    path: '/billing',
    label: 'Billing',
    summary: 'Invoices, receipts, and outstanding dues',
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long,
    section: AppSection.business,
  ),
  analytics(
    path: '/analytics',
    label: 'Analytics',
    summary: 'Volume, revenue, and referring doctors',
    icon: Icons.insights_outlined,
    selectedIcon: Icons.insights,
    section: AppSection.business,
  ),
  catalog(
    path: '/catalog',
    label: 'Test Catalog',
    summary: 'Tests, prices, and departments',
    icon: Icons.biotech_outlined,
    selectedIcon: Icons.biotech,
    section: AppSection.laboratory,
  ),
  settings(
    path: '/settings',
    label: 'Settings',
    summary: 'Letterhead, users, printers, and backup',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
    section: AppSection.system,
  );

  const AppRoute({
    required this.path,
    required this.label,
    required this.summary,
    required this.icon,
    required this.selectedIcon,
    required this.section,
  });

  final String path;
  final String label;
  final String summary;
  final IconData icon;
  final IconData selectedIcon;
  final AppSection section;

  static AppRoute match(String path) {
    for (final route in AppRoute.values) {
      if (route.path == path) return route;
    }
    return AppRoute.dashboard;
  }
}

Widget buildScreen(AppRoute route) {
  return switch (route) {
    AppRoute.dashboard => const DashboardScreen(),
    AppRoute.patients => const PatientsScreen(),
    AppRoute.newOrder => const NewOrderScreen(),
    AppRoute.pendingSamples => const PendingSamplesScreen(),
    AppRoute.results => const ResultsEntryScreen(),
    AppRoute.verification => const VerificationScreen(),
    AppRoute.reports => const ReportsScreen(),
    AppRoute.billing => const BillingScreen(),
    AppRoute.analytics => const AnalyticsScreen(),
    AppRoute.catalog => const CatalogScreen(),
    AppRoute.settings => const SettingsScreen(),
  };
}
