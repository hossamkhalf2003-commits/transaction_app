// ... existing imports ...
// ignore_for_file: deprecated_member_use

import 'dart:io'; // Ensure this is imported
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../models/expense_model.dart';
import '../models/category_model.dart';
import 'database_helper.dart';

class ExpenseService extends ChangeNotifier {
  // ... existing singleton setup ...
  static final ExpenseService _instance = ExpenseService._internal();
  factory ExpenseService() => _instance;

  ExpenseService._internal() {
    refreshData();
  }

  List<IncomeItem> _incomes = [];
  List<ExpenseItem> _expenses = [];
  List<CategoryItem> _categories = [];

  List<IncomeItem> get incomes => _incomes;
  List<ExpenseItem> get expenses => _expenses;
  List<CategoryItem> get categories => _categories;

  // NEW: Getter for expenses with attachments only
  List<ExpenseItem> get expensesWithAttachments => _expenses
      .where((e) => e.attachmentPath != null && e.attachmentPath!.isNotEmpty)
      .toList();

  // ... existing getters (budget, etc.) ...
  double get budget => _incomes.fold(0, (sum, item) => sum + item.amount);
  String get budgetDescription => _incomes.map((e) => e.source).join(' + ');
  double get totalExpenses =>
      _expenses.fold(0, (sum, item) => sum + item.amount);
  double get remainingBudget => budget - totalExpenses;

  // ... existing refreshData ...
  Future<void> refreshData() async {
    final expenseMaps = await DatabaseHelper.instance.getAllExpenses();
    _expenses = expenseMaps.map((json) => ExpenseItem.fromJson(json)).toList();

    final incomeMaps = await DatabaseHelper.instance.getAllIncome();
    _incomes = incomeMaps.map((json) => IncomeItem.fromJson(json)).toList();

    final categoryMaps = await DatabaseHelper.instance.getAllCategories();
    _categories = categoryMaps
        .map((json) => CategoryItem.fromJson(json))
        .toList();

    if (_categories.isEmpty) {
      await _addDefaultCategories();
    }

    notifyListeners();
  }

  // ... existing category/income methods ...
  Future<void> _addDefaultCategories() async {
    final defaults = [
      'طعام',
      'مواصلات',
      'فواتير',
      'تسوق',
      'ترفيه',
      'صحة',
      'تعليم',
      'أخرى',
    ];
    for (var name in defaults) {
      await addCategory(name, notify: false);
    }
    final categoryMaps = await DatabaseHelper.instance.getAllCategories();
    _categories = categoryMaps
        .map((json) => CategoryItem.fromJson(json))
        .toList();
    notifyListeners();
  }

  Future<void> addCategory(String name, {bool notify = true}) async {
    final newCat = CategoryItem(
      id: DateTime.now().toIso8601String(),
      name: name,
    );
    await DatabaseHelper.instance.insertCategory(newCat.toJson());
    if (notify) await refreshData();
  }

  Future<void> deleteCategory(String id) async {
    await DatabaseHelper.instance.deleteCategory(id);
    await refreshData();
  }

  Future<void> addExpense(ExpenseItem expense) async {
    await DatabaseHelper.instance.insertExpense(expense.toJson());
    await refreshData();
  }

  Future<void> updateExpense(ExpenseItem expense) async {
    await DatabaseHelper.instance.updateExpense(expense.toJson());
    await refreshData();
  }

  Future<void> deleteExpense(String id) async {
    await DatabaseHelper.instance.deleteExpense(id);
    await refreshData();
  }

  Future<void> deleteAllExpenses() async {
    await DatabaseHelper.instance.deleteAllExpenses();
    await refreshData();
  }

  Future<void> deleteMultipleExpenses(List<String> ids) async {
    await DatabaseHelper.instance.deleteMultipleExpenses(ids);
    await refreshData();
  }

  // NEW: Remove Attachment from Expense
  Future<void> removeAttachment(String expenseId) async {
    final index = _expenses.indexWhere((e) => e.id == expenseId);
    if (index != -1) {
      final oldExpense = _expenses[index];

      // Create copy with null attachment
      final updatedExpense = ExpenseItem(
        id: oldExpense.id,
        title: oldExpense.title,
        amount: oldExpense.amount,
        date: oldExpense.date,
        category: oldExpense.category,
        attachmentPath: null, // Remove path
      );

      await DatabaseHelper.instance.updateExpense(updatedExpense.toJson());
      await refreshData();
    }
  }

  // ... existing income methods ...
  Future<void> addIncome(String source, double amount) async {
    final newIncome = IncomeItem(
      id: DateTime.now().toIso8601String(),
      source: source,
      amount: amount,
    );
    await DatabaseHelper.instance.insertIncome(newIncome.toJson());
    await refreshData();
  }

  Future<void> removeIncome(String id) async {
    await DatabaseHelper.instance.deleteIncome(id);
    await refreshData();
  }

  void setBudget(double amount, String description) {
    _incomes.clear();
    addIncome(description.isEmpty ? 'الميزانية' : description, amount);
  }

  // ... existing backup/restore logic ...
  Future<void> backupData(BuildContext context) async {
    try {
      final dbPath = await DatabaseHelper.instance.getDbPath();
      final file = File(dbPath);
      if (!await file.exists()) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('لا توجد قاعدة بيانات للحفظ')),
          );
        }
        return;
      }

      String targetPath;
      String fileName =
          'backup_expenses_${DateTime.now().year}_${DateTime.now().month}_${DateTime.now().day}.db';

      if (Platform.isAndroid) {
        targetPath = '/storage/emulated/0/Download/$fileName';
      } else {
        final directory = await getApplicationDocumentsDirectory();
        targetPath = '${directory.path}/$fileName';
      }

      await file.copy(targetPath);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم حفظ النسخة الاحتياطية في:\n$targetPath'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'مشاركة',
              textColor: Colors.white,
              onPressed: () {
                Share.shareXFiles([
                  XFile(targetPath),
                ], text: 'نسخة احتياطية - مصروفاتي');
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('فشل النسخ الاحتياطي: $e')));
      }
    }
  }

  Future<void> restoreData(BuildContext context) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles();
      if (result != null) {
        final String sourcePath = result.files.single.path!;

        final bool isValid = await DatabaseHelper.instance.isDatabaseValid(
          sourcePath,
        );

        if (!isValid) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('الملف المختار تالف أو ليس قاعدة بيانات صحيحة'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }

        await DatabaseHelper.instance.close();
        final dbPath = await DatabaseHelper.instance.getDbPath();
        final File sourceFile = File(sourcePath);
        await sourceFile.copy(dbPath);

        await refreshData();

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم استعادة البيانات بنجاح!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشلت الاستعادة: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      await refreshData();
    }
  }
}
