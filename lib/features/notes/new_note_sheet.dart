import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/glass/glass_sheet.dart';

void showNewNoteSheet(BuildContext context) {
  showGlassSheet<void>(
    context,
    builder: (sheetContext) {
      void go(String type) {
        Navigator.of(sheetContext).pop();
        context.push('/editor/baru?type=$type');
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Action(icon: Icons.notes_rounded, label: 'Catatan biasa', onTap: () => go('biasa')),
          _Action(icon: Icons.key_rounded, label: 'Akun dan password', onTap: () => go('akun')),
        ],
      );
    },
  );
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 56,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      onTap: onTap,
    );
  }
}
