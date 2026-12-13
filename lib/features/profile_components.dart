import 'package:flutter/material.dart';

import 'ui_components.dart';

/// Shared public identity styling; callers supply only authorized profile fields.
class CampusProfileHeader extends StatelessWidget {
  const CampusProfileHeader({
    super.key,
    required this.name,
    required this.role,
    required this.department,
    this.jobTitle = '',
    this.company = '',
    this.education = '',
    this.verified = false,
    this.avatar,
  });
  final String name, role, department, jobTitle, company, education;
  final bool verified;
  final Widget? avatar;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: campusPrimary,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: CampusColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            avatar ??
                CircleAvatar(
                  radius: 36,
                  backgroundColor: CampusColors.apricot,
                  child: MemberAvatar(name, radius: 30),
                ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      StatusPill(role),
                      if (verified) const StatusPill('Verified member'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        if (department.trim().isNotEmpty) ...[
          const SizedBox(height: 20),
          _detail(Icons.school_outlined, department),
        ],
        if (education.isNotEmpty) ...[
          const SizedBox(height: 10),
          _detail(Icons.history_edu_outlined, education),
        ],
        if (jobTitle.trim().isNotEmpty || company.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          _detail(
            Icons.work_outline,
            [jobTitle, company].where((s) => s.trim().isNotEmpty).join(' · '),
          ),
        ],
      ],
    ),
  );

  Widget _detail(IconData icon, String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: CampusColors.apricot),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(color: Colors.white, height: 1.5),
        ),
      ),
    ],
  );
}

class ProfileSection extends StatelessWidget {
  const ProfileSection({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
  });
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: campusPrimary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    ),
  );
}
