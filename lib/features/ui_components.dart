import 'package:flutter/material.dart';

const campusTeal = Color(0xFF107D78);
const campusMuted = Color(0xFF738095);

class MemberAvatar extends StatelessWidget {
  const MemberAvatar(this.name, {super.key, this.radius = 22});
  final String name;
  final double radius;
  @override
  Widget build(BuildContext context) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2);
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFE6F3F0),
      child: Text(
        parts.map((p) => p.characters.first).join().toUpperCase(),
        style: TextStyle(
          color: campusTeal,
          fontSize: radius * .55,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xFFE6F3F0),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: campusTeal,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.subtitle, this.action});
  final String title;
  final String? subtitle;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    subtitle!,
                    style: const TextStyle(color: campusMuted, height: 1.5),
                  ),
                ),
            ],
          ),
        ),
        ?action,
      ],
    ),
  );
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel(
    this.title,
    this.message, {
    super.key,
    this.icon = Icons.forum_outlined,
  });
  final String title, message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          Icon(icon, size: 34, color: campusTeal),
          const SizedBox(height: 14),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: campusMuted),
          ),
        ],
      ),
    ),
  );
}

String campusTime(dynamic timestamp) {
  if (timestamp == null) return '';
  final d = timestamp.toDate().toLocal() as DateTime;
  return '${d.day}/${d.month} · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
