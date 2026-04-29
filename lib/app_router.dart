import 'package:go_router/go_router.dart';
import 'pages/dashboard_page.dart';
import 'pages/add_expense_page.dart';
import 'pages/expenses_page.dart';
import 'pages/create_report_page.dart';
import 'pages/bills_manager_page.dart'; // Import new page
import 'models/expense_model.dart';

class AppRouter {
  static final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/add-expense',
        builder: (context, state) {
          final expenseToEdit = state.extra as ExpenseItem?;
          return AddExpensePage(expenseToEdit: expenseToEdit);
        },
      ),
      GoRoute(
        path: '/expenses',
        builder: (context, state) => const ExpensesPage(),
      ),
      GoRoute(
        path: '/create-report',
        builder: (context, state) => const CreateReportPage(),
      ),
      // New Route
      GoRoute(
        path: '/bills-manager',
        builder: (context, state) => const BillsManagerPage(),
      ),
    ],
  );
}