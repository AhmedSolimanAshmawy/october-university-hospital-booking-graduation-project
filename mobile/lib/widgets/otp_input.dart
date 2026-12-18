import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';

/// 6-box one-time-code field backed by ONE hidden text field, so it supports
/// typing, pasting, backspace and SMS auto-fill (Android/iOS "one-time code").
class OtpInput extends StatefulWidget {
  final TextEditingController controller;
  final int length;

  /// Called once all digits have been entered (typed or pasted).
  final ValueChanged<String>? onCompleted;
  const OtpInput({super.key, required this.controller, this.length = 6, this.onCompleted});

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChange);
    _focus.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _onChange() {
    _refresh();
    final t = widget.controller.text;
    if (t.length == widget.length) widget.onCompleted?.call(t);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    _focus.removeListener(_refresh);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    final activeIndex = text.length < widget.length ? text.length : widget.length - 1;
    // digits are always left-to-right, even in the Arabic layout
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Semantics(
        label: 'One-time code',
        textField: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _focus.requestFocus(),
          child: SizedBox(
            height: 56,
            child: Stack(children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(widget.length, (i) {
                  final active = _focus.hasFocus && i == activeIndex;
                  return Container(
                    width: 44,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: active ? kPrimary : kBorder, width: active ? 2 : 1),
                    ),
                    child: Text(i < text.length ? text[i] : '',
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800, color: kNavy)),
                  );
                }),
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: 0,
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focus,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    enableInteractiveSelection: false,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(widget.length),
                    ],
                    decoration: const InputDecoration(border: InputBorder.none, counterText: ''),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
