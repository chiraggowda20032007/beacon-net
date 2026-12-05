import 'package:flutter/material.dart';

import '../user_profile.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.onSaved, this.initialProfile});

  final Future<void> Function(UserProfile profile) onSaved;
  final UserProfile? initialProfile;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initialProfile?.name);
  late final _age = TextEditingController(
    text: widget.initialProfile?.age.toString(),
  );
  late final _allergies = TextEditingController(
    text: widget.initialProfile?.allergies,
  );
  late final _conditions = TextEditingController(
    text: widget.initialProfile?.conditions,
  );
  late final _contact = TextEditingController(
    text: widget.initialProfile?.emergencyContact,
  );
  late String _bloodGroup = widget.initialProfile?.bloodGroup ?? 'Unknown';
  bool _saving = false;
  static const _bloodGroups = [
    'Unknown',
    'A+',
    'A−',
    'B+',
    'B−',
    'AB+',
    'AB−',
    'O+',
    'O−',
  ];

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _allergies.dispose();
    _conditions.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.onSaved(
        UserProfile(
          name: _name.text.trim(),
          age: int.parse(_age.text),
          bloodGroup: _bloodGroup,
          allergies: _allergies.text.trim(),
          conditions: _conditions.text.trim(),
          emergencyContact: _contact.text.trim(),
        ),
      );
      if (mounted && widget.initialProfile != null) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.initialProfile == null ? 'Set up your profile' : 'Edit profile',
      ),
    ),
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            const Text(
              'Help responders prepare',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Your information stays on this device until you send an SOS.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 22),
            _field(
              _name,
              'Full name',
              required: true,
              icon: Icons.person_outline,
            ),
            const SizedBox(height: 14),
            _field(
              _age,
              'Age',
              required: true,
              icon: Icons.cake_outlined,
              keyboard: TextInputType.number,
              validator: (value) {
                final age = int.tryParse(value ?? '');
                return age == null || age < 1 || age > 120
                    ? 'Enter an age from 1 to 120'
                    : null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _bloodGroup,
              decoration: const InputDecoration(
                labelText: 'Blood group',
                prefixIcon: Icon(Icons.bloodtype_outlined),
                border: OutlineInputBorder(),
              ),
              items: _bloodGroups
                  .map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value)),
                  )
                  .toList(),
              onChanged: (value) =>
                  setState(() => _bloodGroup = value ?? 'Unknown'),
            ),
            const SizedBox(height: 14),
            _field(
              _allergies,
              'Allergies',
              icon: Icons.warning_amber_outlined,
              hint: 'For example: penicillin',
            ),
            const SizedBox(height: 14),
            _field(
              _conditions,
              'Medical conditions',
              icon: Icons.medical_information_outlined,
              hint: 'For example: asthma',
            ),
            const SizedBox(height: 14),
            _field(
              _contact,
              'Emergency contact',
              required: true,
              icon: Icons.call_outlined,
              keyboard: TextInputType.phone,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(_saving ? 'Saving…' : 'Save profile'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    IconData? icon,
    TextInputType? keyboard,
    String? hint,
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: controller,
    keyboardType: keyboard,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
      border: const OutlineInputBorder(),
    ),
    validator:
        validator ??
        (value) => required && (value == null || value.trim().isEmpty)
            ? 'This field is required'
            : null,
  );
}
