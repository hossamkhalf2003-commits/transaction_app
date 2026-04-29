// ignore_for_file: deprecated_member_use

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:archive/archive_io.dart'; // Required for ZIP creation
import '../app_colors.dart';
import '../services/expense_service.dart';
import '../models/expense_model.dart';

class CreateReportPage extends StatelessWidget {
  const CreateReportPage({super.key});

  // ===========================================================================
  // SHARED SAVE & EXPORT HELPER
  // ===========================================================================

  Future<void> _saveAndShareFile(
    BuildContext context,
    File file,
    String fileName,
  ) async {
    try {
      // 1. Define the target permanent path
      String? savePath;

      if (Platform.isAndroid) {
        // Try saving to public Downloads folder on Android
        final downloadDir = Directory('/storage/emulated/0/Download');
        if (await downloadDir.exists()) {
          savePath = '${downloadDir.path}/$fileName';
        } else {
          // Fallback to external storage (Android/data/...)
          final externalDir = await getExternalStorageDirectory();
          savePath = '${externalDir?.path}/$fileName';
        }
      } else {
        // iOS: Save to Documents directory
        final docsDir = await getApplicationDocumentsDirectory();
        savePath = '${docsDir.path}/$fileName';
      }

      // 2. Copy the file to the permanent location
      // Check if we need to rename to avoid overwrites (optional, simple override here)
      final permanentFile = await file.copy(savePath);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم حفظ الملف في: ${permanentFile.path}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }

      // 3. Share the file (standard behavior)
      // ignore
      await Share.shareXFiles([
        XFile(file.path),
      ], text: 'مشاركة التقرير: $fileName');
    } catch (e) {
      debugPrint("Save Error: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('حدث خطأ أثناء حفظ الملف'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ===========================================================================
  // ZIP EXPORT LOGIC
  // ===========================================================================

  Future<void> _exportAttachmentsZip(
    BuildContext context,
    List<ExpenseItem> expenses,
  ) async {
    try {
      final expensesWithFiles = expenses
          .where((e) => e.attachmentPath != null)
          .toList();

      if (expensesWithFiles.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('لا توجد مرفقات لتصديرها')),
          );
        }
        return;
      }

      final directory = await getTemporaryDirectory();
      final zipFileName =
          'archive_${DateTime.now().millisecondsSinceEpoch}.zip';
      final zipPath = '${directory.path}/$zipFileName';
      final encoder = ZipFileEncoder();
      encoder.create(zipPath);

      for (var e in expensesWithFiles) {
        final file = File(e.attachmentPath!);
        if (await file.exists()) {
          final extension = e.attachmentPath!.split('.').last;
          final safeTitle = e.title
              .replaceAll(RegExp(r'[^\w\s]+'), '')
              .replaceAll(' ', '_');
          final fileName =
              "${e.date.year}-${e.date.month}-${e.date.day}_${e.category}_$safeTitle.$extension";
          encoder.addFile(file, fileName);
        }
      }

      encoder.close();

      // Save and Share
      if (context.mounted) {
        await _saveAndShareFile(context, File(zipPath), zipFileName);
      }
    } catch (e) {
      debugPrint("ZIP Error: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('حدث خطأ أثناء إنشاء الملف المضغوط'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ===========================================================================
  // EXPENSES REPORT LOGIC
  // ===========================================================================

  Future<void> _exportExpensesPdf(
    BuildContext context,
    List<ExpenseItem> expenses,
    double total,
  ) async {
    try {
      final doc = pw.Document();
      final fontData = await rootBundle.load("assets/fonts/Cairo-Regular.ttf");
      final ttf = pw.Font.ttf(fontData);

      doc.addPage(
        pw.Page(
          theme: pw.ThemeData.withFont(base: ttf),
          textDirection: pw.TextDirection.rtl,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Header(
                  level: 0,
                  child: pw.Text(
                    'تقرير المصروفات',
                    style: pw.TextStyle(
                      font: ttf,
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'التاريخ: ${DateTime.now().toString().split(' ')[0]}',
                      style: pw.TextStyle(font: ttf),
                    ),
                    pw.Text(
                      'الإجمالي: $total جنيه',
                      style: pw.TextStyle(
                        font: ttf,
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 20),
                pw.Table.fromTextArray(
                  border: pw.TableBorder.all(),
                  headerDecoration: const pw.BoxDecoration(
                    color: PdfColors.grey300,
                  ),
                  headers: ['التاريخ', 'التصنيف', 'الوصف', 'المبلغ'],
                  data: expenses
                      .map(
                        (e) => [
                          "${e.date.year}-${e.date.month}-${e.date.day}",
                          e.category,
                          e.title,
                          "${e.amount} جنيه",
                        ],
                      )
                      .toList(),
                  headerStyle: pw.TextStyle(
                    font: ttf,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  cellStyle: pw.TextStyle(font: ttf),
                  cellAlignment: pw.Alignment.centerRight,
                  cellAlignments: {
                    0: pw.Alignment.center,
                    3: pw.Alignment.centerLeft,
                  },
                ),
              ],
            );
          },
        ),
      );

      // Save to Temp
      final directory = await getTemporaryDirectory();
      final fileName =
          'expenses_report_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(await doc.save());

      // Save to Device & Share
      if (context.mounted) {
        await _saveAndShareFile(context, file, fileName);
      }
    } catch (e) {
      debugPrint("PDF Error: $e");
    }
  }

  Future<void> _exportExpensesExcel(
    BuildContext context,
    List<ExpenseItem> expenses,
  ) async {
    var excel = Excel.createExcel();
    excel.rename(excel.getDefaultSheet()!, 'المصروفات');
    Sheet sheet = excel['المصروفات'];

    sheet.appendRow([
      TextCellValue('التاريخ'),
      TextCellValue('التصنيف'),
      TextCellValue('الوصف'),
      TextCellValue('المبلغ'),
    ]);

    for (var e in expenses) {
      sheet.appendRow([
        TextCellValue("${e.date.year}-${e.date.month}-${e.date.day}"),
        TextCellValue(e.category),
        TextCellValue(e.title),
        DoubleCellValue(e.amount),
      ]);
    }

    var fileBytes = excel.save();
    var directory = await getTemporaryDirectory();
    final fileName =
        'expenses_excel_${DateTime.now().millisecondsSinceEpoch}.xlsx';
    File file = File('${directory.path}/$fileName');
    await file.create(recursive: true);
    await file.writeAsBytes(fileBytes!);

    if (context.mounted) {
      await _saveAndShareFile(context, file, fileName);
    }
  }

  // ===========================================================================
  // INCOME REPORT LOGIC
  // ===========================================================================

  Future<void> _exportIncomePdf(
    BuildContext context,
    List<IncomeItem> incomes,
    double totalBudget,
  ) async {
    try {
      final doc = pw.Document();
      final fontData = await rootBundle.load("assets/fonts/Cairo-Regular.ttf");
      final ttf = pw.Font.ttf(fontData);

      doc.addPage(
        pw.Page(
          theme: pw.ThemeData.withFont(base: ttf),
          textDirection: pw.TextDirection.rtl,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Header(
                  level: 0,
                  child: pw.Text(
                    'تقرير مصادر الدخل',
                    style: pw.TextStyle(
                      font: ttf,
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'التاريخ: ${DateTime.now().toString().split(' ')[0]}',
                      style: pw.TextStyle(font: ttf),
                    ),
                    pw.Text(
                      'إجمالي الدخل: $totalBudget جنيه',
                      style: pw.TextStyle(
                        font: ttf,
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 20),
                pw.Table.fromTextArray(
                  border: pw.TableBorder.all(),
                  headerDecoration: const pw.BoxDecoration(
                    color: PdfColors.green100,
                  ),
                  headers: ['المصدر', 'المبلغ'],
                  data: incomes
                      .map((e) => [e.source, "${e.amount} جنيه"])
                      .toList(),
                  headerStyle: pw.TextStyle(
                    font: ttf,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  cellStyle: pw.TextStyle(font: ttf),
                  cellAlignment: pw.Alignment.centerRight,
                  cellAlignments: {1: pw.Alignment.centerLeft},
                ),
              ],
            );
          },
        ),
      );

      final directory = await getTemporaryDirectory();
      final fileName =
          'income_report_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(await doc.save());

      if (context.mounted) {
        await _saveAndShareFile(context, file, fileName);
      }
    } catch (e) {
      debugPrint("PDF Error: $e");
    }
  }

  Future<void> _exportIncomeExcel(
    BuildContext context,
    List<IncomeItem> incomes,
  ) async {
    var excel = Excel.createExcel();
    excel.rename(excel.getDefaultSheet()!, 'الدخل');
    Sheet sheet = excel['الدخل'];

    sheet.appendRow([TextCellValue('المصدر'), TextCellValue('المبلغ')]);

    for (var e in incomes) {
      sheet.appendRow([TextCellValue(e.source), DoubleCellValue(e.amount)]);
    }

    var fileBytes = excel.save();
    var directory = await getTemporaryDirectory();
    final fileName =
        'income_excel_${DateTime.now().millisecondsSinceEpoch}.xlsx';
    File file = File('${directory.path}/$fileName');
    await file.create(recursive: true);
    await file.writeAsBytes(fileBytes!);

    if (context.mounted) {
      await _saveAndShareFile(context, file, fileName);
    }
  }

  // ===========================================================================
  // UI BUILD METHOD
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ExpenseService(),
      builder: (context, child) {
        final service = ExpenseService();
        final theme = Theme.of(context);
        final textColor = theme.colorScheme.onBackground;
        final cardColor = theme.colorScheme.surface;

        final totalExpenses = service.totalExpenses;
        final totalBudget = service.budget;
        final expenses = service.expenses;
        final incomes = service.incomes;

        // Calculate Category Stats
        final Map<String, double> categoryMap = {};
        for (var e in expenses) {
          categoryMap[e.category] = (categoryMap[e.category] ?? 0) + e.amount;
        }

        final categoryStats = categoryMap.entries.map((e) {
          return {
            'name': e.key,
            'amount': e.value,
            'color': _getCategoryColor(e.key),
            'icon': _getCategoryIcon(e.key),
          };
        }).toList();

        categoryStats.sort(
          (a, b) => (b['amount'] as double).compareTo(a['amount'] as double),
        );

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(
              'التقارير الشهرية',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w900,
                fontSize: 22,
              ),
            ),
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: textColor),
              onPressed: () => context.pop(),
            ),
            actions: [
              // Updated Export Menu
              PopupMenuButton<String>(
                icon: Icon(Icons.download, color: textColor),
                tooltip: 'تصدير التقارير',
                onSelected: (value) {
                  switch (value) {
                    case 'exp_pdf':
                      _exportExpensesPdf(context, expenses, totalExpenses);
                      break;
                    case 'exp_excel':
                      _exportExpensesExcel(context, expenses);
                      break;
                    case 'exp_zip':
                      _exportAttachmentsZip(context, expenses);
                      break;
                    case 'inc_pdf':
                      _exportIncomePdf(context, incomes, totalBudget);
                      break;
                    case 'inc_excel':
                      _exportIncomeExcel(context, incomes);
                      break;
                  }
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  // Expenses Section
                  const PopupMenuItem<String>(
                    enabled: false,
                    child: Text(
                      '--- تقارير المصروفات ---',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'exp_pdf',
                    child: Row(
                      children: [
                        Icon(Icons.picture_as_pdf, color: Colors.red, size: 22),
                        SizedBox(width: 10),
                        Text(
                          'ملف PDF',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'exp_excel',
                    child: Row(
                      children: [
                        Icon(Icons.table_view, color: Colors.green, size: 22),
                        SizedBox(width: 10),
                        Text(
                          'ملف Excel',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'exp_zip',
                    child: Row(
                      children: [
                        Icon(Icons.folder_zip, color: Colors.purple, size: 22),
                        SizedBox(width: 10),
                        Text(
                          'أرشيف الفواتير (ZIP)',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  // Income Section
                  const PopupMenuItem<String>(
                    enabled: false,
                    child: Text(
                      '--- تقارير الدخل ---',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'inc_pdf',
                    child: Row(
                      children: [
                        Icon(
                          Icons.picture_as_pdf,
                          color: Colors.blue,
                          size: 22,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'ملف PDF',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'inc_excel',
                    child: Row(
                      children: [
                        Icon(Icons.table_view, color: Colors.orange, size: 22),
                        SizedBox(width: 10),
                        Text(
                          'ملف Excel',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Summary Card
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'إجمالي المصروفات',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${totalExpenses.toStringAsFixed(0)} جنيه',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.pie_chart,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                if (categoryStats.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Text(
                      'لا توجد بيانات للتحليل',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else ...[
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'تحليل حسب التصنيف',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...categoryStats.map((cat) {
                    final double amount = cat['amount'] as double;
                    final double percentage = totalExpenses == 0
                        ? 0
                        : amount / totalExpenses;
                    return _buildCategoryStatItem(
                      name: cat['name'] as String,
                      amount: amount,
                      percentage: percentage,
                      color: cat['color'] as Color,
                      icon: cat['icon'] as IconData,
                      textColor: textColor,
                      cardColor: cardColor,
                    );
                  }),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // Helper Widgets
  Widget _buildCategoryStatItem({
    required String name,
    required double amount,
    required double percentage,
    required Color color,
    required IconData icon,
    required Color textColor,
    required Color cardColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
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
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(percentage * 100).toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: color,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${amount.toStringAsFixed(0)} جنيه',
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage,
              backgroundColor: color.withOpacity(0.1),
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 10,
            ),
          ),
        ],
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'طعام':
        return const Color(0xFFFFB74D);
      case 'مواصلات':
        return const Color(0xFF64B5F6);
      case 'تسوق':
        return const Color(0xFFBA68C8);
      case 'فواتير':
        return const Color(0xFFE57373);
      default:
        return AppColors.primary;
    }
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
