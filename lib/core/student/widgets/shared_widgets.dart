import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// A section title + optional "See all" link, used by the Dashboard shell
/// (S2) to head each horizontally-scrollable preview row.
class SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onSeeAll;

  const SectionHeader({super.key, required this.title, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              child: const Text('See all'),
            ),
        ],
      ),
    );
  }
}

/// Generic horizontally-scrollable row of cards, used by every Dashboard
/// (S2) preview section (Recommended Courses, My Enrolled Courses, etc).
class HorizontalPreviewRow extends StatelessWidget {
  final List<Widget> children;
  final double height;
  final Widget? emptyState;

  const HorizontalPreviewRow({
    super.key,
    required this.children,
    this.height = 180,
    this.emptyState,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty && emptyState != null) {
      return SizedBox(height: height, child: Center(child: emptyState));
    }
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: children.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) => children[index],
      ),
    );
  }
}

/// Status pill used across Assignments (S5), Projects (S6), and
/// Notifications (S9) — e.g. "Not submitted" / "Submitted" / "Graded".
class StatusBadge extends StatelessWidget {
  final String label;
  final StatusBadgeKind kind;

  const StatusBadge({super.key, required this.label, required this.kind});

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    switch (kind) {
      case StatusBadgeKind.neutral:
        bg = Colors.grey.shade200;
        fg = Colors.black87;
        break;
      case StatusBadgeKind.info:
        bg = AppColors.secondary;
        fg = AppColors.primary;
        break;
      case StatusBadgeKind.success:
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF15803D);
        break;
      case StatusBadgeKind.warning:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

enum StatusBadgeKind { neutral, info, success, warning }

/// Small reusable loading indicator, centered.
class CenteredLoader extends StatelessWidget {
  const CenteredLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

/// Simple empty-state placeholder with an icon + message.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const EmptyState({super.key, required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: Colors.black26),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }
}
