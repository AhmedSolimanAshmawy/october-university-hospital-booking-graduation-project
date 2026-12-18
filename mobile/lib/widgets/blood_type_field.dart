import 'package:flutter/material.dart' hide Text;
import 'tr_text.dart';
import '../core/health.dart';
import '../core/theme.dart';
import 'picker_field.dart';

/// Optional blood-type picker. [value] '' = not specified.
class BloodTypeField extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const BloodTypeField({super.key, required this.value, required this.onChanged});

  void _open(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        builder: (ctx) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            children: [
              const Text('Blood type',
                  style: TextStyle(color: kNavy, fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              for (final t in ['', ...kBloodTypes])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(t.isEmpty ? 'Not specified' : t),
                  trailing: t == value ? const Icon(Icons.check, color: kPrimary) : null,
                  onTap: () {
                    onChanged(t);
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => PickerField(
        label: 'Blood type (optional)',
        hint: 'Not specified',
        icon: Icons.water_drop_outlined,
        value: value.isEmpty ? null : value,
        onTap: () => _open(context),
      );
}
