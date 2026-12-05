import 'package:material_ui/material_ui.dart';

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
  late final _phone = TextEditingController(
    text: widget.initialProfile?.phoneNumber,
  );
  late final _allergies = TextEditingController(
    text: widget.initialProfile?.allergies,
  );
  late final _conditions = TextEditingController(
    text: widget.initialProfile?.conditions,
  );
  static const _genders = [
    'Prefer not to say',
    'Female',
    'Male',
    'Non-binary',
    'Other',
  ];
  static const _bloodGroups = [
    'Unknown',
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];
  late String _gender = _genders.contains(widget.initialProfile?.gender)
      ? widget.initialProfile!.gender
      : _genders.first;
  late String _bloodGroup =
      _bloodGroups.contains(widget.initialProfile?.bloodGroup)
      ? widget.initialProfile!.bloodGroup
      : _bloodGroups.first;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _phone.dispose();
    _allergies.dispose();
    _conditions.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final profile = UserProfile(
        name: _name.text.trim(),
        age: int.parse(_age.text),
        gender: _gender,
        bloodGroup: _bloodGroup,
        allergies: _allergies.text.trim(),
        conditions: _conditions.text.trim(),
        phoneNumber: _phone.text.trim(),
      );
      await widget.onSaved(profile);
      if (mounted && widget.initialProfile != null) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save profile: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      automaticallyImplyLeading: widget.initialProfile != null,
      title: Text(
        widget.initialProfile == null ? 'Set up your profile' : 'Edit profile',
      ),
    ),
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const Text(
              'Patient information',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Enter this once. It is saved on this phone and included when you send an SOS.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            _textField(_name, 'Full name', required: true),
            const SizedBox(height: 12),
            _textField(
              _age,
              'Age',
              required: true,
              keyboardType: TextInputType.number,
              validator: (value) {
                final age = int.tryParse(value ?? '');
                return age == null || age < 1 || age > 120
                    ? 'Enter an age from 1 to 120'
                    : null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              decoration: const InputDecoration(
                labelText: 'Gender',
                border: OutlineInputBorder(),
              ),
              items: _genders
                  .map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value)),
                  )
                  .toList(),
              onChanged: (value) =>
                  setState(() => _gender = value ?? _genders.first),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _bloodGroup,
              decoration: const InputDecoration(
                labelText: 'Blood group',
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
            const SizedBox(height: 12),
            _textField(
              _phone,
              'Phone number',
              required: true,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            _textField(_allergies, 'Allergies (optional)'),
            const SizedBox(height: 12),
            _textField(_conditions, 'Medical conditions (optional)'),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(_saving ? 'Saving...' : 'Save and continue'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _textField(
    TextEditingController controller,
    String label, {
    bool required = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: controller,
    keyboardType: keyboardType,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    validator:
        validator ??
        (value) => required && (value == null || value.trim().isEmpty)
            ? 'This field is required'
            : null,
  );
}
