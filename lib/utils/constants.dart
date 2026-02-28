import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF4A90D9);
  static const secondary = Color(0xFFFF8C42);
  static const background = Color(0xFFF5F7FF);
  static const cardBg = Color(0xFFFFFFFF);
  static const textDark = Color(0xFF2C3E50);
  static const textMedium = Color(0xFF5D6D7E);
  static const success = Color(0xFF27AE60);
  static const error = Color(0xFFE74C3C);
  static const warning = Color(0xFFF39C12);
  static const step1 = Color(0xFF6C63FF);
  static const step2 = Color(0xFF4ECDC4);
  static const step3 = Color(0xFFFF6B6B);
}

class ApiEndpoints {
  static const String geminiBase =
      'https://generativelanguage.googleapis.com/v1beta';
  static const String geminiModel = 'gemini-3-pro-image-preview';
  static const String veoModel = 'veo-3.1-fast-generate-preview';
}
