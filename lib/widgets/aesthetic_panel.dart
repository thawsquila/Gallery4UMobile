import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AestheticPanel extends StatelessWidget {
  final Widget child;
  final Widget? side;
  const AestheticPanel({super.key, required this.child, this.side});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth > 760;
        return Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 1000),
            margin: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppColors.muted.withValues(alpha: 0.2),
                  blurRadius: 40,
                  spreadRadius: 0,
                  offset: const Offset(0, 20),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(28.0),
                    child: child,
                  ),
                ),
                if (wide)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: _RightPanel(child: side),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RightPanel extends StatelessWidget {
  final Widget? child;
  const _RightPanel({this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF93A5CF), Color(0xFFE4EFE9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Center(
        child: child ??
            Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.photo_library_rounded, size: 72, color: Colors.white),
                SizedBox(height: 12),
                Text('Gallery4U', style: TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.w700)),
              ],
            ),
      ),
    );
  }
}
