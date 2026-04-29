// ignore_for_file: deprecated_member_use

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:open_file/open_file.dart';
import 'package:share_plus/share_plus.dart';
import '../app_colors.dart';
import '../services/expense_service.dart';
import '../models/expense_model.dart';

class BillsManagerPage extends StatelessWidget {
  const BillsManagerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ExpenseService(),
      builder: (context, child) {
        final service = ExpenseService();
        final bills = service.expensesWithAttachments;
        final theme = Theme.of(context);
        final textColor = theme.colorScheme.onBackground;

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(
              'إدارة الفواتير والمرفقات',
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
          body: bills.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.attach_file,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'لا توجد فواتير مرفقة',
                        style: TextStyle(color: Colors.grey[600], fontSize: 16),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: bills.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final expense = bills[index];
                    return _buildBillCard(context, expense, service);
                  },
                ),
        );
      },
    );
  }

  Widget _buildBillCard(
    BuildContext context,
    ExpenseItem expense,
    ExpenseService service,
  ) {
    final file = File(expense.attachmentPath!);
    final bool isPdf = expense.attachmentPath!.toLowerCase().endsWith('.pdf');
    final String dateStr =
        "${expense.date.year}-${expense.date.month}-${expense.date.day}";

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(8),
          ),
          child: isPdf
              ? const Icon(Icons.picture_as_pdf, color: Colors.red)
              : ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    file,
                    fit: BoxFit.cover,
                    errorBuilder: (c, o, s) => const Icon(Icons.broken_image),
                  ),
                ),
        ),
        title: Text(
          expense.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(dateStr, style: const TextStyle(fontSize: 12)),
            Text(
              '${expense.amount.toStringAsFixed(0)} جنيه',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Share
            IconButton(
              icon: const Icon(Icons.share, color: Colors.blue),
              onPressed: () {
                Share.shareXFiles([
                  XFile(expense.attachmentPath!),
                ], text: 'فاتورة: ${expense.title}');
              },
            ),
            // Delete
            IconButton(
              icon: const Icon(Icons.delete_forever, color: Colors.red),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('حذف المرفق'),
                    content: const Text(
                      'هل أنت متأكد من حذف هذا الملف من السجل؟ (لن يتم حذف المصروف نفسه)',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('إلغاء'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          service.removeAttachment(expense.id);
                          Navigator.pop(ctx);
                        },
                        child: const Text('حذف'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
        onTap: () {
          // Open file
          OpenFile.open(expense.attachmentPath);
        },
      ),
    );
  }
}
