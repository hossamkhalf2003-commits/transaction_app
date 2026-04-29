// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:open_file/open_file.dart';
import '../app_colors.dart';
import '../services/expense_service.dart';
import '../models/expense_model.dart';

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  // Tracks the IDs of selected items
  final Set<String> _selectedIds = {};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ExpenseService(),
      builder: (context, child) {
        final service = ExpenseService();
        final theme = Theme.of(context);
        // ignore: 
        final textColor = theme.colorScheme.onBackground;
        final secondaryTextColor = isDark(context)
            ? AppColors.textSecondaryDark
            : AppColors.textSecondaryLight;
        final cardColor = theme.colorScheme.surface;

        final expenses = service.expenses;

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            title: _isSelectionMode
                ? Text(
                    '${_selectedIds.length} محدد',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : Text(
                    'المصروفات',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: _isSelectionMode
                ? IconButton(
                    icon: Icon(Icons.close, color: textColor),
                    onPressed: () => setState(() => _selectedIds.clear()),
                  )
                : IconButton(
                    icon: Icon(Icons.arrow_back, color: textColor),
                    onPressed: () => context.pop(),
                  ),
            actions: [
              if (_isSelectionMode) ...[
                // Select All Button
                IconButton(
                  icon: const Icon(Icons.select_all),
                  color: textColor,
                  tooltip: 'تحديد الكل',
                  onPressed: () {
                    setState(() {
                      if (_selectedIds.length == expenses.length) {
                        _selectedIds.clear();
                      } else {
                        _selectedIds.addAll(expenses.map((e) => e.id));
                      }
                    });
                  },
                ),
                // Delete Selected Button
                IconButton(
                  icon: const Icon(Icons.delete),
                  color: AppColors.negative,
                  tooltip: 'حذف المحدد',
                  onPressed: () => _showDeleteConfirmation(
                    context,
                    'حذف المحدد',
                    'هل أنت متأكد من حذف ${_selectedIds.length} عنصر؟',
                    () {
                      service.deleteMultipleExpenses(_selectedIds.toList());
                      setState(() => _selectedIds.clear());
                    },
                  ),
                ),
              ] else if (expenses.isNotEmpty) ...[
                // Delete All Button (Normal Mode)
                IconButton(
                  icon: const Icon(Icons.delete_forever),
                  color: AppColors.negative,
                  tooltip: 'حذف الكل',
                  onPressed: () => _showDeleteConfirmation(
                    context,
                    'حذف الكل',
                    'هل أنت متأكد من حذف جميع المصروفات؟ لا يمكن التراجع عن هذا الإجراء.',
                    () => service.deleteAllExpenses(),
                  ),
                ),
              ],
            ],
          ),
          body: expenses.isEmpty
              ? Center(
                  child: Text(
                    'لا توجد مصروفات',
                    style: TextStyle(color: secondaryTextColor),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: expenses.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final expense = expenses[index];
                    final isSelected = _selectedIds.contains(expense.id);

                    return _buildExpenseItem(
                      context: context,
                      expense: expense,
                      cardColor: cardColor,
                      textColor: textColor,
                      secondaryTextColor: secondaryTextColor,
                      isSelected: isSelected,
                      onTap: () {
                        if (_isSelectionMode) {
                          setState(() {
                            isSelected
                                ? _selectedIds.remove(expense.id)
                                : _selectedIds.add(expense.id);
                          });
                        }
                      },
                      onLongPress: () {
                        setState(() {
                          _selectedIds.add(expense.id);
                        });
                      },
                      onDelete: () => service.deleteExpense(expense.id),
                    );
                  },
                ),
        );
      },
    );
  }

  bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  void _showDeleteConfirmation(
    BuildContext context,
    String title,
    String content,
    VoidCallback onConfirm,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: Text(title),
          content: Text(content),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                onConfirm();
                Navigator.of(ctx).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.negative,
                foregroundColor: Colors.white,
              ),
              child: const Text('حذف'),
            ),
          ],
        );
      },
    );
  }

  void _openAttachment(BuildContext context, String path) async {
    final result = await OpenFile.open(path);
    if (result.type != ResultType.done) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تعذر فتح الملف')));
      }
    }
  }

  Widget _buildExpenseItem({
    required BuildContext context,
    required ExpenseItem expense,
    required Color cardColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isSelected,
    required VoidCallback onTap,
    required VoidCallback onLongPress,
    required VoidCallback onDelete,
  }) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 16, 16, 16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withOpacity(0.1) : cardColor,
          borderRadius: BorderRadius.circular(16.0),
          border: isSelected
              ? Border.all(color: AppColors.primary, width: 2)
              : null,
          boxShadow: [
            if (!isSelected)
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                spreadRadius: 1,
                blurRadius: 5,
                offset: const Offset(0, 3),
              ),
          ],
        ),
        child: Row(
          children: [
            // Selection Checkbox or Category Icon
            if (_isSelectionMode)
              Padding(
                padding: const EdgeInsets.only(left: 12.0),
                child: Icon(
                  isSelected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: isSelected ? AppColors.primary : Colors.grey,
                ),
              )
            else
              Container(
                width: 48,
                height: 48,
                margin: const EdgeInsets.only(left: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _getCategoryIcon(expense.category),
                  color: AppColors.primary,
                  size: 24,
                ),
              ),

            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          expense.title,
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (expense.attachmentPath != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: GestureDetector(
                            onTap: () => _openAttachment(
                              context,
                              expense.attachmentPath!,
                            ),
                            child: const Icon(
                              Icons.attachment,
                              size: 18,
                              color: Colors.blue,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${expense.date.year}-${expense.date.month}-${expense.date.day}",
                    style: TextStyle(color: secondaryTextColor, fontSize: 14),
                  ),
                ],
              ),
            ),

            // Amount
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '-${expense.amount.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: AppColors.negative,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  'جنيه',
                  style: TextStyle(color: secondaryTextColor, fontSize: 12),
                ),
              ],
            ),

            if (!_isSelectionMode) ...[
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue, size: 22),
                tooltip: 'تعديل',
                onPressed: () => context.push('/add-expense', extra: expense),
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.grey,
                  size: 22,
                ),
                tooltip: 'حذف',
                onPressed: () => _showDeleteConfirmation(
                  context,
                  'حذف المصروف',
                  'هل أنت متأكد؟',
                  onDelete,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'طعام':
        return Icons.restaurant;
      case 'مواصلات':
        return Icons.directions_car;
      case 'تسوق':
        return Icons.shopping_bag;
      case 'فواتير':
        return Icons.receipt_long;
      case 'ترفيه':
        return Icons.movie;
      case 'صحة':
        return Icons.medical_services;
      case 'تعليم':
        return Icons.school;
      default:
        return Icons.category;
    }
  }
}
