import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/finance/presentation/finance_screen.dart';
import '../../features/finance/presentation/add_transaction_screen.dart';
import '../../features/finance/presentation/savings_goals_screen.dart';
import '../../features/finance/presentation/budget_limits_screen.dart';
import '../../features/finance/presentation/bank_sync_screen.dart';
import '../../features/nutrition/presentation/nutrition_screen.dart';
import '../../features/nutrition/presentation/add_food_screen.dart';
import '../../features/hydration/presentation/hydration_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/reminders/presentation/reminders_screen.dart';
import '../../features/insights/presentation/insights_screen.dart';
import '../../features/scanner/presentation/barcode_scan_screen.dart';
import '../../features/scanner/presentation/receipt_scan_screen.dart';
import '../../features/scanner/presentation/food_scan_screen.dart';
import '../../features/reports/presentation/report_screen.dart';
import '../../features/sus/presentation/sus_evaluation_screen.dart';
import '../../shared/widgets/app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/login',
    routes: [
      // Auth routes
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // Main app shell with bottom nav
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/finance',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: FinanceScreen(),
            ),
          ),
          GoRoute(
            path: '/nutrition',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: NutritionScreen(),
            ),
          ),
          GoRoute(
            path: '/insights',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: InsightsScreen(),
            ),
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ProfileScreen(),
            ),
          ),
        ],
      ),

      // Detail/add routes (full screen, no bottom nav)
      GoRoute(
        path: '/finance/add',
        builder: (context, state) => const AddTransactionScreen(),
      ),
      GoRoute(
        path: '/finance/savings',
        builder: (context, state) => const SavingsGoalsScreen(),
      ),
      GoRoute(
        path: '/finance/budgets',
        builder: (context, state) => const BudgetLimitsScreen(),
      ),
      GoRoute(
        path: '/finance/sync',
        builder: (context, state) => const BankSyncScreen(),
      ),
      GoRoute(
        path: '/nutrition/add',
        builder: (context, state) => const AddFoodScreen(),
      ),
      GoRoute(
        path: '/hydration',
        builder: (context, state) => const HydrationScreen(),
      ),
      GoRoute(
        path: '/reminders',
        builder: (context, state) => const RemindersScreen(),
      ),
      GoRoute(
        path: '/scanner/receipt',
        builder: (context, state) => const ReceiptScanScreen(),
      ),
      GoRoute(
        path: '/scanner/food',
        builder: (context, state) => const FoodScanScreen(),
      ),
      GoRoute(
        path: '/nutrition/scan',
        builder: (context, state) => const FoodScanScreen(),
      ),
      GoRoute(
        path: '/scanner/barcode',
        builder: (context, state) => const BarcodeScanScreen(),
      ),
      GoRoute(
        path: '/reports',
        builder: (context, state) => const ReportScreen(),
      ),
      GoRoute(
        path: '/profile/sus',
        builder: (context, state) => const SUSEvaluationScreen(),
      ),
    ],
  );
});

