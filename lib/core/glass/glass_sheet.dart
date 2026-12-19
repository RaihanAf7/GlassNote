import 'dart:ui';
import 'package:flutter/material.dart';
import '../motion.dart';

/// Bottom sheet kaca: sudut atas 24, naik dengan sedikit membal.
Future<T?> showGlassSheet<T>(BuildContext context, {required WidgetBuilder builder}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  final reduced = Motion.reduced(context);
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    elevation: 0,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: AnimationStyle(
      duration: reduced ? Duration.zero : Motion.sheetIn,
      reverseDuration: reduced ? Duration.zero : Motion.sheetOut,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeIn,
    ),
    builder: (context) => ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: dark ? 0.24 : 0.78),
                Colors.white.withValues(alpha: dark ? 0.12 : 0.56),
              ],
            ),
            border: Border(
              top: BorderSide(
                color: Colors.white.withValues(alpha: dark ? 0.28 : 0.75),
                width: 1.2,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  builder(context),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
