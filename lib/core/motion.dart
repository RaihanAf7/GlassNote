import 'package:flutter/material.dart';

/// Konstanta durasi dan kurva animasi. Ubah di sini untuk seluruh aplikasi.
class Motion {
  Motion._();

  static const pageEnter = Duration(milliseconds: 380);
  static const pageCurve = Curves.easeOutCubic;
  static const pageSlide = 12.0;
  static const stagger = Duration(milliseconds: 40);
  static const maxStagger = 8;

  static const tabBar = Duration(milliseconds: 450);
  static const tabCurve = Curves.easeOutBack;

  static const editorIn = Duration(milliseconds: 340);
  static const editorOut = Duration(milliseconds: 200);
  static const editorSlide = 36.0;

  static const sheetIn = Duration(milliseconds: 400);
  static const sheetOut = Duration(milliseconds: 180);

  static const press = Duration(milliseconds: 180);
  static const pressCurve = Curves.easeOut;
  static const cardScale = 0.98;
  static const buttonScale = 0.93;

  static const fab = Duration(milliseconds: 250);
  static const fabCurve = Curves.easeOutBack;

  static const toggle = Duration(milliseconds: 300);
  static const toggleCurve = Curves.easeOutBack;

  static const syncSpin = Duration(milliseconds: 800);
  static const shake = Duration(milliseconds: 380);
  static const lock = Duration(milliseconds: 450);
  static const lockCurve = Curves.elasticOut;
  static const toast = Duration(milliseconds: 250);
  static const toastHold = Duration(seconds: 2);
  static const theme = Duration(milliseconds: 300);

  /// True bila pengguna meminta kurangi animasi.
  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  /// Durasi yang menjadi nol bila animasi dikurangi.
  static Duration d(BuildContext context, Duration value) =>
      reduced(context) ? Duration.zero : value;
}
