import 'package:flutter/material.dart';
import 'app_router.dart';
import 'app_colors.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TransactionApp());
}

class TransactionApp extends StatelessWidget {
  const TransactionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'لوحة التحكم',

      // ربط الراوتر
      routerConfig: AppRouter.router,

      // فرض اتجاه النص من اليمين لليسار
      builder: (context, child) {
        return Directionality(textDirection: TextDirection.rtl, child: child!);
      },

      // 1. فرض الوضع الفاتح دائماً
      themeMode: ThemeMode.light,

      // 2. إعدادات الثيم الفاتح فقط
      theme: ThemeData(
        fontFamily: 'Manrope',
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.backgroundLight,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light, // تأكيد السطوع الفاتح
        ),
      ),

      // تم حذف darkTheme من هنا
    );
  }
}
