import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/journal_tokens.dart';

class SignupVerification extends StatefulWidget {
  const SignupVerification({
    super.key,
    required this.maskedAddress,
    required this.code,
    required this.sentAt,
    required this.busy,
    required this.localMail,
    required this.fromRegistration,
    required this.verify,
    required this.resend,
    required this.back,
  });
  final String maskedAddress;
  final TextEditingController code;
  final DateTime? sentAt;
  final bool busy, localMail, fromRegistration;
  final VoidCallback verify, resend, back;

  @override
  State<SignupVerification> createState() => _SignupVerificationState();
}

class _SignupVerificationState extends State<SignupVerification> {
  static const validity = Duration(minutes: 5);
  static const resendDelay = Duration(minutes: 1);
  final focus = FocusNode();
  Timer? timer;

  int remaining(Duration lifetime) {
    final sent = widget.sentAt;
    if (sent == null) return 0;
    final ms = sent.add(lifetime).difference(DateTime.now()).inMilliseconds;
    return (ms / 1000).ceil().clamp(0, lifetime.inSeconds);
  }

  void restartClock() {
    timer?.cancel();
    if (remaining(validity) == 0) return;
    timer = Timer.periodic(const Duration(seconds: 1), (tick) {
      if (remaining(validity) == 0) tick.cancel();
      setState(() {});
    });
  }

  @override
  void initState() {
    super.initState();
    restartClock();
  }

  @override
  void didUpdateWidget(SignupVerification oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sentAt != widget.sentAt) restartClock();
  }

  @override
  void dispose() {
    timer?.cancel();
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = remaining(validity), wait = remaining(resendDelay);
    final time =
        '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Enter the six-digit code from your registration email.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            color: JournalTokens.tint,
            borderRadius: BorderRadius.circular(JournalTokens.controlRadius),
          ),
          child: Text.rich(
            TextSpan(
              text: 'Code for ',
              children: [
                TextSpan(
                  text: widget.maskedAddress,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ),
        if (widget.localMail)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Local testing uses the Mailpit inbox on your computer.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: 24),
        if (widget.sentAt != null) ...[
          Text(
            time,
            textAlign: TextAlign.center,
            semanticsLabel:
                'Code time remaining: ${seconds ~/ 60} minutes, ${seconds % 60} seconds',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            seconds > 0
                ? 'Code expires in'
                : 'Request a new code if yours has expired.',
            textAlign: TextAlign.center,
          ),
        ] else
          const Text(
            'Codes expire five minutes after they are sent.',
            textAlign: TextAlign.center,
          ),
        const SizedBox(height: 20),
        FormField<String>(
          validator: (_) => RegExp(r'^[0-9]{6}$').hasMatch(widget.code.text)
              ? null
              : 'Enter six digits.',
          builder: (state) => Column(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 348),
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final scale = MediaQuery.textScalerOf(context);
                    final segmented =
                        bounds.maxWidth / 6 >= scale.scale(22) + 10;
                    final style = Theme.of(context).textTheme.titleLarge!
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        );
                    final cell = bounds.maxWidth / 6;
                    final input = TextField(
                      key: const ValueKey('Verification code'),
                      controller: widget.code,
                      focusNode: focus,
                      enabled: !widget.busy,
                      autofocus:
                          MediaQuery.sizeOf(context).width >=
                          JournalTokens.compact,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      autocorrect: false,
                      enableSuggestions: false,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      onChanged: state.didChange,
                      onSubmitted: (_) => widget.verify(),
                      textAlignVertical: TextAlignVertical.center,
                      style: segmented
                          ? style.copyWith(
                              color: Colors.transparent,
                              letterSpacing: math.max(
                                0,
                                cell / scale.scale(1) - 14,
                              ),
                            )
                          : style,
                      showCursor: !segmented,
                      expands: segmented,
                      minLines: segmented ? null : 1,
                      maxLines: segmented ? null : 1,
                      decoration: segmented
                          ? null
                          : const InputDecoration(
                              labelText: 'Verification code',
                            ),
                    );
                    if (!segmented) return input;
                    return SizedBox(
                      height: math.max(56, scale.scale(36)),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Semantics(label: 'Verification code', child: input),
                          IgnorePointer(
                            child: ExcludeSemantics(
                              child: ListenableBuilder(
                                listenable: Listenable.merge([
                                  widget.code,
                                  focus,
                                ]),
                                builder: (context, _) {
                                  final value = widget.code.value;
                                  final selection = value.selection;
                                  final caret =
                                      (selection.isValid
                                              ? selection.extentOffset
                                              : value.text.length)
                                          .clamp(0, 5);
                                  return Row(
                                    children: List.generate(6, (index) {
                                      final focused =
                                          focus.hasFocus && index == caret;
                                      final selected =
                                          focus.hasFocus &&
                                          selection.isValid &&
                                          index >= selection.start &&
                                          index < selection.end;
                                      final digit = index < value.text.length
                                          ? value.text[index]
                                          : '';
                                      return Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 3,
                                          ),
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: selected
                                                  ? JournalTokens.tint
                                                  : JournalTokens.surface,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    JournalTokens.controlRadius,
                                                  ),
                                              border: Border.all(
                                                color: focused
                                                    ? JournalTokens.primary
                                                    : state.hasError
                                                    ? JournalTokens.error
                                                    : JournalTokens.outline,
                                                width: focused ? 2 : 1,
                                              ),
                                            ),
                                            child: Center(
                                              child: focused && digit.isEmpty
                                                  ? Container(
                                                      width: 1.5,
                                                      height: scale.scale(23),
                                                      color: JournalTokens.ink,
                                                    )
                                                  : Text(digit, style: style),
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              if (state.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      state.errorText!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: widget.busy ? null : widget.verify,
          child: const Text('Verify email'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: widget.busy || wait > 0 ? null : widget.resend,
          child: Text(wait > 0 ? 'Resend code in ${wait}s' : 'Resend code'),
        ),
        TextButton.icon(
          onPressed: widget.busy ? null : widget.back,
          icon: const Icon(Icons.arrow_back, size: 18),
          label: Text(
            widget.fromRegistration ? 'Back to registration' : 'Back to login',
          ),
        ),
      ],
    );
  }
}
