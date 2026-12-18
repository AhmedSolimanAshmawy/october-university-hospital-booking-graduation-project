import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'tr_text.dart';
import '../core/l10n/tr.dart';
import '../core/theme.dart';

class AppField extends StatefulWidget {
  final String label, hint;
  final IconData icon;
  final bool password;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  const AppField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    this.password = false,
    this.controller,
    this.onChanged,
    this.keyboardType,
    this.inputFormatters,
  });

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  bool hide = true;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 8),
            child: Text(widget.label,
                style: const TextStyle(
                    color: kNavy, fontWeight: FontWeight.w700, fontSize: 15)),
          ),
          TextField(
            controller: widget.controller,
            onChanged: widget.onChanged,
            keyboardType: widget.keyboardType,
            inputFormatters: widget.inputFormatters,
            obscureText: widget.password && hide,
            decoration: InputDecoration(
              hintText: context.tr(widget.hint),
              hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
              prefixIcon: Icon(widget.icon, color: const Color(0xFF9CA3AF)),
              suffixIcon: widget.password
                  ? IconButton(
                      icon: Icon(
                          hide ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          color: kGrey),
                      onPressed: () => setState(() => hide = !hide))
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 18),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: kBorder)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: kPrimary, width: 1.5)),
            ),
          ),
        ],
      );
}
