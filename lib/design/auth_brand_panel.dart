import 'package:flutter/material.dart';

import 'journal_tokens.dart';
import 'member_home_style.dart';

/// Shares composition, scrolling and typography across the public identity routes.
/// Auth state and the single Form remain owned by the entry controller.
class AuthShell extends StatelessWidget {
  const AuthShell({
    super.key,
    required this.title,
    required this.routeName,
    required this.form,
  });
  final String title, routeName;
  final Widget form;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: MediaQuery.sizeOf(context).width < 600
        ? JournalTokens.surface
        : JournalTokens.paper,
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, bounds) {
          final compact = bounds.maxWidth < 600;
          final registration = routeName == 'register';
          final verification = routeName == 'otp';
          final padding = compact ? 20.0 : 36.0;
          return SingleChildScrollView(
            key: ValueKey(routeName),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: bounds.maxHeight),
              child: Align(
                alignment: compact || registration
                    ? Alignment.topCenter
                    : Alignment.center,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: compact
                        ? 0
                        : bounds.maxHeight < 720
                        ? 8
                        : 32,
                    horizontal: compact ? 0 : 24,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: (registration ? 620.0 : 448.0) + 2 * padding,
                    ),
                    child: Material(
                      color: JournalTokens.surface,
                      shape: RoundedRectangleBorder(
                        side: compact
                            ? BorderSide.none
                            : const BorderSide(color: JournalTokens.line),
                        borderRadius: BorderRadius.circular(compact ? 0 : 12),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(padding),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(
                              alignment: verification
                                  ? Alignment.center
                                  : Alignment.centerLeft,
                              child: const CampusBrand(),
                            ),
                            SizedBox(height: compact ? 16 : 24),
                            const Divider(height: 1),
                            SizedBox(height: compact ? 20 : 24),
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                textAlign: verification
                                    ? TextAlign.center
                                    : TextAlign.start,
                                style: HomeStyle.heading(compact ? 34 : 40),
                              ),
                            ),
                            const SizedBox(height: 8),
                            form,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class AuthFieldPair extends StatelessWidget {
  const AuthFieldPair({super.key, required this.first, required this.second});
  final Widget first, second;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final paired =
          box.maxWidth >= 560 &&
          MediaQuery.textScalerOf(context).scale(16) <= 20;
      final width = paired
          ? (box.maxWidth - JournalTokens.inset) / 2
          : box.maxWidth;
      return Wrap(
        spacing: JournalTokens.inset,
        children: [
          SizedBox(width: width, child: first),
          SizedBox(width: width, child: second),
        ],
      );
    },
  );
}

class RegistrationRoleChoice extends StatelessWidget {
  const RegistrationRoleChoice({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final String value;
  final ValueChanged<String>? onChanged;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final role in ['Student', 'Alumni'])
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              animationDuration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : JournalTokens.settle,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              backgroundColor: value == role
                  ? JournalTokens.tint
                  : JournalTokens.surface,
              side: BorderSide(
                color: value == role
                    ? JournalTokens.primary
                    : JournalTokens.line,
              ),
            ),
            onPressed: onChanged == null ? null : () => onChanged!(role),
            child: Semantics(
              label: role,
              selected: value == role,
              hint: role == 'Student'
                  ? 'Current student with a Sahiwal student email.'
                  : 'Graduate with a personal email. An administrator reviews your application.',
              excludeSemantics: true,
              child: Row(
                children: [
                  Icon(
                    role == 'Student'
                        ? Icons.school_outlined
                        : Icons.work_outline,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          role,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          role == 'Student'
                              ? 'Current student with a Sahiwal student email.'
                              : 'Graduate with a personal email. An administrator reviews your application.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    role == value
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}
