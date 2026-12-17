import 'package:flutter/material.dart';

import '../design/journal_tokens.dart';

/// Edits ordered tags while keeping the existing comma-separated draft contract.
class ProjectTermsField extends StatefulWidget {
  const ProjectTermsField({
    super.key,
    required this.label,
    required this.value,
    required this.enabled,
    this.onChanged,
  });
  final String label;
  final TextEditingController value;
  final bool enabled;
  final VoidCallback? onChanged;

  @override
  State<ProjectTermsField> createState() => _ProjectTermsFieldState();
}

class _ProjectTermsFieldState extends State<ProjectTermsField> {
  final entry = TextEditingController();
  final focus = FocusNode();
  late final terms = widget.value.text
      .split(',')
      .map((v) => v.trim())
      .where((v) => v.isNotEmpty)
      .toList();
  int? editIndex;
  String? error;
  List<String> get current {
    final result = [...terms];
    final pending = entry.text
        .split(',')
        .map((v) => v.trim())
        .where((v) => v.isNotEmpty);
    result.insertAll(editIndex ?? result.length, pending);
    return result;
  }

  String? problem(List<String> items) {
    if (items.isEmpty) return 'Enter at least one value.';
    if (items.join(', ').length > 300) {
      return 'Use up to 300 characters in total.';
    }
    if (items.map((v) => v.toLowerCase()).toSet().length != items.length) {
      return 'Each value must be different.';
    }
    return null;
  }

  void save() {
    final text = current.join(', ');
    if (widget.value.text != text) {
      widget.value.text = text;
      widget.onChanged?.call();
    }
  }

  void commit() {
    if (entry.text.trim().isEmpty) return;
    final values = current;
    setState(() {
      error = problem(values);
      if (error == null) {
        terms
          ..clear()
          ..addAll(values);
        editIndex = null;
        entry.clear();
      }
    });
    save();
  }

  @override
  void dispose() {
    entry.dispose();
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: entry,
          focusNode: focus,
          enabled: widget.enabled,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: widget.label,
            helperText: 'Press Enter or + to add. Select a value to edit.',
            helperMaxLines: 2,
            errorText: error,
            suffixIcon: IconButton(
              tooltip: 'Add to ${widget.label.toLowerCase()}',
              onPressed: widget.enabled ? commit : null,
              icon: const Icon(Icons.add),
            ),
          ),
          validator: (_) => problem(current),
          onChanged: (v) {
            if (error != null) setState(() => error = null);
            if (v.endsWith(',')) {
              commit();
            } else {
              save();
            }
          },
          onFieldSubmitted: (_) {
            commit();
            focus.requestFocus();
          },
        ),
        Wrap(
          spacing: 8,
          runSpacing: 2,
          children: [
            for (var i = 0; i < terms.length; i++)
              InputChip(
                label: Text(terms[i]),
                deleteButtonTooltipMessage: 'Remove ${terms[i]}',
                onPressed: !widget.enabled
                    ? null
                    : () {
                        final selected = terms[i];
                        commit();
                        final index = terms.indexOf(selected);
                        if (error != null || index < 0) return;
                        setState(() {
                          editIndex = index;
                          entry.text = terms.removeAt(index);
                          entry.selection = TextSelection(
                            baseOffset: 0,
                            extentOffset: entry.text.length,
                          );
                        });
                        focus.requestFocus();
                      },
                onDeleted: !widget.enabled
                    ? null
                    : () {
                        setState(() {
                          terms.removeAt(i);
                          if (editIndex != null && i < editIndex!) {
                            editIndex = editIndex! - 1;
                          }
                          error = null;
                        });
                        save();
                      },
              ),
          ],
        ),
      ],
    ),
  );
}

/// Ordinary fixed options follow the field and remain in the current route.
class ProjectChoiceField extends StatelessWidget {
  const ProjectChoiceField({
    super.key,
    required this.label,
    required this.items,
    required this.value,
    required this.onChanged,
    this.optional = false,
    this.error,
  });
  final String label;
  final List<String> items;
  final String? value, error;
  final bool optional;
  final ValueChanged<String?>? onChanged;
  @override
  Widget build(BuildContext context) => FormField<String>(
    initialValue: value,
    validator: (_) => value == null ? error : null,
    builder: (field) => LayoutBuilder(
      builder: (context, box) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelLarge),
            MenuAnchor(
              // The option list stores a scroll offset independently of its tile.
              key: PageStorageKey<String>(label),
              crossAxisUnconstrained: false,
              style: MenuStyle(
                minimumSize: WidgetStatePropertyAll(Size(box.maxWidth, 0)),
                maximumSize: WidgetStatePropertyAll(Size(box.maxWidth, 264)),
                backgroundColor: const WidgetStatePropertyAll(
                  JournalTokens.surface,
                ),
              ),
              menuChildren: [
                for (final item in <String?>[if (optional) null, ...items])
                  MenuItemButton(
                    onPressed: () {
                      field.didChange(item);
                      onChanged?.call(item);
                    },
                    style: MenuItemButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    trailingIcon: value == item
                        ? const Icon(Icons.check)
                        : null,
                    child: Text(item ?? 'Any'),
                  ),
              ],
              builder: (c, controller, _) => OutlinedButton(
                onPressed: onChanged == null
                    ? null
                    : () => controller.isOpen
                          ? controller.close()
                          : controller.open(),
                child: Row(
                  children: [
                    Expanded(child: Text(value ?? (optional ? 'Any' : label))),
                    const Icon(Icons.expand_more),
                  ],
                ),
              ),
            ),
            if (field.hasError)
              Text(
                field.errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        );
      },
    ),
  );
}
