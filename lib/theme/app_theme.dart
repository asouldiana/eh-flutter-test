import 'package:flutter/material.dart';
class AppTheme {
  static ThemeData light() {
    const seed = Color(0xFF5B8DEF);
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light);
    return ThemeData(useMaterial3:true,colorScheme:scheme,scaffoldBackgroundColor:const Color(0xFFF7F8FC),
      appBarTheme:const AppBarTheme(backgroundColor:Color(0xFFF7F8FC),surfaceTintColor:Colors.transparent,elevation:0,foregroundColor:Color(0xFF111827)),
      cardTheme:CardThemeData(color:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14))),
      inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:const Color(0xFFEEF1F8),border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide.none)));
  }
  static ThemeData dark()=>light();
}
