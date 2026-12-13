import 'package:flutter/material.dart';

import '../backend/academic_catalog.dart';
import 'academic_selectors.dart';

class AcademicCorrection extends StatefulWidget {
  const AcademicCorrection({
    super.key,
    required this.account,
    this.applicant = false,
    this.repository = const CatalogRepository(),
  });
  final Map<String, dynamic> account;
  final bool applicant;
  final CatalogRepository repository;
  @override
  State<AcademicCorrection> createState() => _AcademicCorrectionState();
}

class _AcademicCorrectionState extends State<AcademicCorrection> {
  final form = GlobalKey<FormState>();
  AcademicSelection selected = const AcademicSelection();
  bool busy = false, historical = false;
  String reason = '', year = '', degree = '';
  String? error;
  bool get wantsProgram =>
      !widget.applicant ||
      (widget.account['requestedFields'] as List).contains('degree');
  @override
  void initState() {
    super.initState();
    selected = AcademicSelection.recorded(
      widget.account['academicSelection'] as List? ?? const [],
    );
    year = widget.account['graduationYear'] ?? '';
    degree = widget.account['degree'] ?? '';
    historical = widget.applicant && widget.account['programId'] == null;
  }

  Future<void> send() async {
    if (busy || !form.currentState!.validate()) return;
    if (widget.applicant) {
      Navigator.pop(context, {
        'version': widget.account['statusVersion'],
        if (wantsProgram && historical) 'degree': degree.trim(),
        if (wantsProgram && !historical) 'academicSelection': selected.ids,
        if ((widget.account['requestedFields'] as List).contains(
          'graduationYear',
        ))
          'graduationYear': year,
      });
      return;
    }
    setState(() => busy = true);
    try {
      await widget.repository.rpc('campus_academic_request', {
        'selection': selected.ids,
        'expected': widget.account['statusVersion'],
        'explanation': reason.trim(),
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = catalogError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.applicant
          ? 'Update graduation details'
          : 'Request academic correction',
    ),
    content: SizedBox(
      width: 450,
      child: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Recorded: ${[widget.account['department'], widget.account['degree']].whereType<String>().join(' · ')}',
              ),
              const SizedBox(height: 16),
              if (wantsProgram) ...[
                if (widget.applicant && widget.account['programId'] == null)
                  CheckboxListTile(
                    value: historical,
                    title: const Text('Historical program for review'),
                    onChanged: (v) => setState(() => historical = v!),
                  ),
                if (historical)
                  TextFormField(
                    initialValue: degree,
                    decoration: const InputDecoration(
                      labelText: 'Historical degree',
                    ),
                    onChanged: (v) => degree = v,
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? 'Enter the recorded degree.'
                        : null,
                  )
                else
                  AcademicSelectors(
                    value: selected,
                    withSemester: widget.account['category'] == 'Student',
                    repository: widget.repository,
                    onChanged: (v) => setState(() => selected = v),
                  ),
              ],
              if (widget.applicant &&
                  (widget.account['requestedFields'] as List).contains(
                    'graduationYear',
                  ))
                TextFormField(
                  initialValue: year,
                  decoration: const InputDecoration(
                    labelText: 'Graduation year',
                  ),
                  onChanged: (v) => year = v,
                  validator: (v) => RegExp(r'^\d{4}$').hasMatch(v ?? '')
                      ? null
                      : 'Enter a four-digit year.',
                ),
              if (!widget.applicant)
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Reason for correction',
                  ),
                  maxLength: 500,
                  onChanged: (v) => reason = v,
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'A reason is required.' : null,
                ),
              if (error != null) Text(error!),
              if (busy) const LinearProgressIndicator(),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: busy ? null : send,
        child: Text(widget.applicant ? 'Submit information' : 'Request review'),
      ),
    ],
  );
}
