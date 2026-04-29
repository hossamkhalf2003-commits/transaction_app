// ignore_for_file: use_build_context_synchronously, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import '../app_colors.dart';
import '../services/expense_service.dart';
import '../models/expense_model.dart';

class AddExpensePage extends StatefulWidget {
  final ExpenseItem? expenseToEdit;

  const AddExpensePage({super.key, this.expenseToEdit});

  @override
  State<AddExpensePage> createState() => _AddExpensePageState();
}

class _AddExpensePageState extends State<AddExpensePage> {
  final _amountController = TextEditingController();
  final _titleController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String _selectedCategory = 'طعام';

  bool _hasBill = false;
  String? _attachmentPath;

  // No hardcoded list anymore! We will get it from the Service.

  @override
  void initState() {
    super.initState();
    if (widget.expenseToEdit != null) {
      final e = widget.expenseToEdit!;
      _amountController.text = e.amount.toString();
      _titleController.text = e.title;
      _selectedDate = e.date;
      _selectedCategory =
          e.category; // Just assign, validation happens in build
      if (e.attachmentPath != null) {
        _hasBill = true;
        _attachmentPath = e.attachmentPath;
      }
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimaryLight,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'png', 'pdf', 'jpeg'],
    );

    if (result != null) {
      setState(() {
        _attachmentPath = result.files.single.path;
      });
    }
  }

  void _saveExpense() {
    if (_amountController.text.isEmpty || _titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الرجاء إدخال المبلغ والوصف'),
          backgroundColor: AppColors.negative,
        ),
      );
      return;
    }

    final isEditing = widget.expenseToEdit != null;

    final expense = ExpenseItem(
      id: isEditing
          ? widget.expenseToEdit!.id
          : DateTime.now().toIso8601String(),
      title: _titleController.text,
      amount: double.tryParse(_amountController.text) ?? 0.0,
      date: _selectedDate,
      category: _selectedCategory,
      attachmentPath: _hasBill ? _attachmentPath : null,
    );

    if (isEditing) {
      ExpenseService().updateExpense(expense);
    } else {
      ExpenseService().addExpense(expense);
    }

    context.pop();
  }

  // --- NEW: Add Category Dialog ---
  void _showAddCategoryDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة تصنيف جديد'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'اسم التصنيف'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                // Wait for the database operation to complete
                await ExpenseService().addCategory(controller.text);

                if (mounted) {
                  setState(() {
                    _selectedCategory =
                        controller.text; // Auto select new category
                  });
                  Navigator.pop(ctx); // Close dialog only after adding
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  // --- NEW: Delete Category Dialog ---
  void _showDeleteCategoryDialog(String id, String name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف "$name"؟'),
        content: const Text(
          'هل أنت متأكد؟ لن يؤثر هذا على المصروفات القديمة المسجلة بهذا التصنيف.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              ExpenseService().deleteCategory(id);
              // If deleted selected category, reset to first available or safe default
              if (_selectedCategory == name) {
                setState(() => _selectedCategory = 'أخرى');
              }
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.negative,
              foregroundColor: Colors.white,
            ),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.colorScheme.onBackground;
    final secondaryTextColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final isEditing = widget.expenseToEdit != null;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          isEditing ? 'تعديل مصروف' : 'إضافة مصروف',
          style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: textColor),
          onPressed: () => context.pop(),
        ),
      ),
      body: AnimatedBuilder(
        animation: ExpenseService(), // Listen to service for category updates
        builder: (context, child) {
          final categories = ExpenseService().categories;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'قيمة المصروف',
                  style: TextStyle(
                    color: secondaryTextColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                  decoration: InputDecoration(
                    hintText: '0.00',
                    suffixText: 'جنيه',
                    suffixStyle: TextStyle(
                      fontSize: 20,
                      color: secondaryTextColor,
                    ),
                    border: InputBorder.none,
                  ),
                ),
                const SizedBox(height: 32),
                _buildSectionLabel('الوصف', secondaryTextColor),
                TextField(
                  controller: _titleController,
                  style: TextStyle(color: textColor),
                  decoration: _inputDecoration(
                    'مثال: عشاء مع الأصدقاء',
                    isDark,
                  ),
                ),
                const SizedBox(height: 24),
                _buildSectionLabel('التاريخ', secondaryTextColor),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.cardDark : AppColors.cardLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.withOpacity(0.2)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          "${_selectedDate.year}-${_selectedDate.month}-${_selectedDate.day}",
                          style: TextStyle(
                            color: textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                Row(
                  children: [
                    Checkbox(
                      value: _hasBill,
                      activeColor: AppColors.primary,
                      onChanged: (value) {
                        setState(() {
                          _hasBill = value ?? false;
                          if (!_hasBill) _attachmentPath = null;
                        });
                      },
                    ),
                    Text(
                      'يوجد فاتورة',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),

                if (_hasBill) ...[
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _pickFile,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.cardDark
                            : AppColors.cardLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.5),
                          style: BorderStyle.solid,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.attach_file,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _attachmentPath != null
                                  ? _attachmentPath!.split('/').last
                                  : 'إرفاق ملف (PDF أو صورة)',
                              style: TextStyle(
                                color: _attachmentPath != null
                                    ? textColor
                                    : secondaryTextColor,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (_attachmentPath != null)
                            const Icon(
                              Icons.check_circle,
                              color: Colors.green,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 24),
                _buildSectionLabel('التصنيف', secondaryTextColor),

                // --- Dynamic Categories Wrap ---
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ...categories.map((categoryItem) {
                      final isSelected = _selectedCategory == categoryItem.name;
                      return InkWell(
                        onLongPress: () => _showDeleteCategoryDialog(
                          categoryItem.id,
                          categoryItem.name,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        child: ChoiceChip(
                          label: Text(categoryItem.name),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected)
                              // ignore: curly_braces_in_flow_control_structures
                              setState(
                                () => _selectedCategory = categoryItem.name,
                              );
                          },
                          selectedColor: AppColors.primary,
                          backgroundColor: isDark
                              ? AppColors.cardDark
                              : AppColors.cardLight,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : textColor,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                          showCheckmark: false,
                        ),
                      );
                    }),
                    // Add Button
                    ActionChip(
                      avatar: const Icon(
                        Icons.add,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      label: const Text('جديد'),
                      backgroundColor: isDark
                          ? AppColors.cardDark
                          : AppColors.cardLight,
                      labelStyle: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                      onPressed: _showAddCategoryDialog,
                    ),
                  ],
                ),

                const SizedBox(height: 48),
                SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _saveExpense,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      isEditing ? 'تحديث المصروف' : 'حفظ المصروف',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionLabel(String text, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 10.0),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold),
    ),
  );
  InputDecoration _inputDecoration(String hint, bool isDark) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: isDark ? AppColors.cardDark : AppColors.cardLight,
    contentPadding: const EdgeInsets.all(16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
  );
}
