import 'package:material_ui/material_ui.dart';

import '../models/sos_packet.dart';
import '../services/location_service.dart';

class AlertScreen extends StatelessWidget {
  const AlertScreen({super.key, required this.packet, this.isIncoming = false});

  final SosPacket packet;
  final bool isIncoming;

  @override
  Widget build(BuildContext context) {
    final patient = packet.patient;
    final locationKnown = packet.location.lat != 0 || packet.location.lng != 0;
    return Scaffold(
      backgroundColor: const Color(0xFFB4232E),
      appBar: AppBar(
        backgroundColor: const Color(0xFFB4232E),
        foregroundColor: Colors.white,
        title: Text(isIncoming ? 'Incoming SOS' : 'SOS sent'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Icon(Icons.sos, color: Colors.white, size: 68),
            Text(
              isIncoming
                  ? 'Emergency alert\nreceived'
                  : 'Emergency alert\nsent',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                height: 1.1,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${packet.emergencyType.name.toUpperCase()} · ${packet.status.name.toUpperCase()}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, letterSpacing: 1.2),
            ),
            const SizedBox(height: 22),
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      patient.name,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const Divider(height: 24),
                    _detail(context, 'Blood group', patient.bloodGroup),
                    _detail(
                      context,
                      'Allergies',
                      patient.allergies.isEmpty
                          ? 'None listed'
                          : patient.allergies,
                    ),
                    _detail(
                      context,
                      'Conditions',
                      patient.conditions.isEmpty
                          ? 'None listed'
                          : patient.conditions,
                    ),
                    _detail(context, 'Emergency contact', patient.contact),
                    _detail(
                      context,
                      'Location',
                      locationKnown
                          ? '${packet.location.lat.toStringAsFixed(5)}, ${packet.location.lng.toStringAsFixed(5)} (±${packet.location.accuracy.toStringAsFixed(0)} m)'
                          : 'Location unavailable',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: locationKnown
                  ? () => _openMaps(
                      context,
                      packet.location.lat,
                      packet.location.lng,
                    )
                  : null,
              icon: const Icon(Icons.map_outlined),
              label: const Text('Open in Maps'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF8F1720),
                minimumSize: const Size.fromHeight(52),
              ),
            ),
            const SizedBox(height: 9),
            const Text(
              'Nearby send requests are not delivery confirmations. Contact local emergency services if needed.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detail(BuildContext context, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 126,
          child: Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? '—' : value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  Future<void> _openMaps(
    BuildContext context,
    double latitude,
    double longitude,
  ) async {
    try {
      await LocationService().openMap(latitude, longitude);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open a map app: $error')),
      );
    }
  }
}
