// ... imports ...
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../app_colors.dart';
import '../services/expense_service.dart';
import '../models/expense_model.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ExpenseService(),
      builder: (context, child) {
        final service = ExpenseService();
        final theme = Theme.of(context);
        final textColor = theme.colorScheme.onBackground;
        final secondaryTextColor = AppColors.textSecondaryLight;
        final cardColor = theme.colorScheme.surface;

        final totalBudget = service.budget;
        final totalExpenses = service.totalExpenses;
        final remainingAmount = service.remainingBudget;
        final progressValue = totalBudget == 0
            ? 0.0
            : (remainingAmount / totalBudget).clamp(0.0, 1.0);

        Color healthColor;
        if (progressValue > 0.5) {
          healthColor = AppColors.positive;
        } else if (progressValue > 0.2) {
          healthColor = Colors.orange;
        } else {
          healthColor = AppColors.negative;
        }

        return Scaffold(
          appBar: AppBar(
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            centerTitle: true,
            title: Text(
              'لوحة التحكم',
              style: TextStyle(
                color: textColor,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              IconButton(
                onPressed: () => _showSettingsMenu(context),
                icon: Icon(Icons.settings, color: textColor),
                tooltip: 'الإعدادات',
              ),
              const SizedBox(width: 8),
            ],
            leading: const SizedBox(width: 56),
            leadingWidth: 56,
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => context.push('/add-expense'),
            backgroundColor: AppColors.primary,
            child: const Icon(Icons.add, color: Colors.white),
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

          body: RefreshIndicator(
            onRefresh: () async {
              await service.refreshData();
            },
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: <Widget>[
                _buildSummaryCard(
                  context: context,
                  progressValue: progressValue,
                  remainingAmount: remainingAmount.toInt(),
                  secondaryTextColor: secondaryTextColor,
                  cardColor: cardColor,
                  healthColor: healthColor,
                ),
                const SizedBox(height: 16.0),
                _buildSecondaryStats(
                  totalBudget: totalBudget.toInt(),
                  totalExpenses: totalExpenses.toInt(),
                  cardColor: cardColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                ),
                const SizedBox(height: 16.0),
                _buildActionButtons(context),
                const SizedBox(height: 24.0),
                _buildRecentActivity(
                  context: context,
                  service: service,
                  textColor: textColor,
                  cardColor: cardColor,
                  secondaryTextColor: secondaryTextColor,
                ),
                const SizedBox(height: 80.0),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSettingsMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                'الإعدادات',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              ListTile(
                leading: const Icon(
                  Icons.account_balance_wallet,
                  color: AppColors.primary,
                ),
                title: const Text('إدارة مصادر الدخل والميزانية'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  Navigator.pop(context);
                  _showIncomeManagerDialog(context);
                },
              ),

              // NEW BUTTON: Bills Manager
              ListTile(
                leading: const Icon(Icons.receipt_long, color: Colors.purple),
                title: const Text('إدارة الفواتير والمرفقات'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/bills-manager');
                },
              ),

              const Divider(),
              ListTile(
                leading: const Icon(Icons.cloud_upload, color: Colors.blue),
                title: const Text('نسخ احتياطي للبيانات (تصدير)'),
                subtitle: const Text('احفظ نسخة من بياناتك لاستعادتها لاحقاً'),
                onTap: () async {
                  Navigator.pop(context);
                  await ExpenseService().backupData(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.cloud_download, color: Colors.orange),
                title: const Text('استعادة البيانات (استيراد)'),
                subtitle: const Text(
                  'سيتم استبدال البيانات الحالية بالملف المختار',
                ),
                onTap: () async {
                  Navigator.pop(context);
                  _showRestoreConfirmation(context);
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  // ... (Rest of the class: _showRestoreConfirmation, _showIncomeManagerDialog, _buildSummaryCard, etc. remains the same)
  // To keep the response concise, I'm hiding the unchanged parts.
  // If you copy this file, ensure you keep the existing helper methods like _buildSummaryCard, etc.

  void _showRestoreConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تنبيه هام'),
        content: const Text(
          'استعادة البيانات ستؤدي إلى حذف جميع البيانات الحالية واستبدالها بالنسخة المختارة.\n\nهل أنت متأكد؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ExpenseService().restoreData(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('استمرار واستعادة'),
          ),
        ],
      ),
    );
  }

  void _showIncomeManagerDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        final service = ExpenseService();
        final sourceController = TextEditingController();
        final amountController = TextEditingController();
        String? editingId;

        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text(
                'مصادر الدخل',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (service.incomes.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Text(
                          'لا توجد مصادر دخل، أضف واحداً.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: service.incomes.length,
                          itemBuilder: (context, index) {
                            final income = service.incomes[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                income.source,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${income.amount.toStringAsFixed(0)} جنيه',
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit,
                                      color: Colors.blue,
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        sourceController.text = income.source;
                                        amountController.text = income.amount
                                            .toString();
                                        editingId = income.id;
                                      });
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: AppColors.negative,
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      showDialog(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text('حذف المصدر'),
                                          content: const Text(
                                            'هل أنت متأكد من حذف مصدر الدخل هذا؟',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(ctx).pop(),
                                              child: const Text('إلغاء'),
                                            ),
                                            ElevatedButton(
                                              onPressed: () {
                                                service.removeIncome(income.id);
                                                if (editingId == income.id) {
                                                  editingId = null;
                                                  sourceController.clear();
                                                  amountController.clear();
                                                }
                                                setState(() {});
                                                Navigator.of(ctx).pop();
                                              },
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    AppColors.negative,
                                                foregroundColor: Colors.white,
                                              ),
                                              child: const Text('حذف'),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    const Divider(),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          editingId == null
                              ? 'إضافة مصدر جديد:'
                              : 'تعديل المصدر:',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (editingId != null)
                          InkWell(
                            onTap: () {
                              setState(() {
                                editingId = null;
                                sourceController.clear();
                                amountController.clear();
                              });
                            },
                            child: const Text(
                              'إلغاء التعديل',
                              style: TextStyle(fontSize: 12, color: Colors.red),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: sourceController,
                            decoration: const InputDecoration(
                              hintText: 'المصدر',
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 1,
                          child: TextField(
                            controller: amountController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              hintText: 'المبلغ',
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final amount = double.tryParse(amountController.text);
                          if (sourceController.text.isNotEmpty &&
                              amount != null) {
                            if (editingId != null) {
                              await service.removeIncome(editingId!);
                              await service.addIncome(
                                sourceController.text,
                                amount,
                              );
                              editingId = null;
                            } else {
                              await service.addIncome(
                                sourceController.text,
                                amount,
                              );
                            }
                            sourceController.clear();
                            amountController.clear();
                            setState(() {});
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        icon: Icon(
                          editingId == null ? Icons.add : Icons.save,
                          size: 18,
                        ),
                        label: Text(editingId == null ? 'إضافة' : 'تحديث'),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('إغلاق'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildSummaryCard({
    required BuildContext context,
    required double progressValue,
    required int remainingAmount,
    required Color secondaryTextColor,
    required Color cardColor,
    required Color healthColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: SizedBox(
          height: 192,
          width: 192,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Transform.rotate(
                angle: -3.14159 / 2,
                child: SizedBox(
                  height: 192,
                  width: 192,
                  child: CircularProgressIndicator(
                    value: progressValue,
                    strokeWidth: 10.0,
                    backgroundColor:
                        Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey.shade700
                        : Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(healthColor),
                    strokeCap: StrokeCap.round,
                  ),
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    'المبلغ المتبقي',
                    style: TextStyle(
                      color: secondaryTextColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '$remainingAmount',
                    style: TextStyle(
                      color: healthColor,
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'جنيه',
                    style: TextStyle(
                      color: secondaryTextColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryStats({
    required int totalBudget,
    required int totalExpenses,
    required Color cardColor,
    required Color textColor,
    required Color secondaryTextColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: _StatCard(
            title: 'إجمالي الميزانية',
            value: '$totalBudget جنيه',
            valueColor: textColor,
            cardColor: cardColor,
            secondaryTextColor: secondaryTextColor,
          ),
        ),
        const SizedBox(width: 16.0),
        Expanded(
          child: _StatCard(
            title: 'إجمالي المصروفات',
            value: '$totalExpenses جنيه',
            valueColor: AppColors.negative,
            cardColor: cardColor,
            secondaryTextColor: secondaryTextColor,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 64,
          child: ElevatedButton.icon(
            onPressed: () => context.push('/add-expense'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.0),
              ),
              elevation: 0,
            ),
            icon: const Icon(Icons.add_circle, size: 24),
            label: const Text(
              'إضافة مصروف',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 12.0),
        Row(
          children: [
            Expanded(
              flex: 1,
              child: _SmallActionButton(
                icon: Icons.receipt_long,
                label: 'المصروفات',
                backgroundColor: AppColors.primary.withOpacity(0.2),
                foregroundColor: AppColors.primary,
                onTap: () => context.push('/expenses'),
              ),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              flex: 2,
              child: _SmallActionButton(
                icon: Icons.assessment,
                label: 'إنشاء تقرير',
                backgroundColor: AppColors.primary.withOpacity(0.2),
                foregroundColor: AppColors.primary,
                onTap: () => context.push('/create-report'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecentActivity({
    required BuildContext context,
    required ExpenseService service,
    required Color textColor,
    required Color cardColor,
    required Color secondaryTextColor,
  }) {
    final recentExpenses = service.expenses.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'أحدث المصروفات',
              style: TextStyle(
                color: textColor,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () => context.push('/expenses'),
              child: const Text('عرض الكل'),
            ),
          ],
        ),
        const SizedBox(height: 8.0),
        if (recentExpenses.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'لا توجد مصروفات بعد',
                style: TextStyle(color: secondaryTextColor),
              ),
            ),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: recentExpenses.map((item) {
              return _ActivityListItem(
                item: item,
                cardColor: cardColor,
                textColor: textColor,
                secondaryTextColor: secondaryTextColor,
              );
            }).toList(),
          ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color valueColor;
  final Color cardColor;
  final Color secondaryTextColor;

  const _StatCard({
    required this.title,
    required this.value,
    required this.valueColor,
    required this.cardColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              color: secondaryTextColor,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onTap;

  const _SmallActionButton({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, size: 24),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityListItem extends StatelessWidget {
  final ExpenseItem item;
  final Color cardColor;
  final Color textColor;
  final Color secondaryTextColor;

  const _ActivityListItem({
    required this.item,
    required this.cardColor,
    required this.textColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: InkWell(
        onTap: () => context.push('/add-expense', extra: item),
        borderRadius: BorderRadius.circular(12.0),
        child: Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(12.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                spreadRadius: 1,
                blurRadius: 5,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    height: 48,
                    width: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getCategoryIcon(item.category),
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12.0),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        item.title,
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        "${item.date.year}-${item.date.month}-${item.date.day}",
                        style: TextStyle(
                          color: secondaryTextColor,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                children: [
                  Text(
                    '-${item.amount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: AppColors.negative,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.edit, color: Colors.blue, size: 18),
                ],
              ),
            ],
          ),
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
