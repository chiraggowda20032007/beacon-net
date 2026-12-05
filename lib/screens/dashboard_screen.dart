import 'package:material_ui/material_ui.dart';

import '../models/sos_request.dart';
import '../services/firebase_service.dart';
import '../services/location_service.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('SOS dashboard')),
    body: StreamBuilder<List<SosRequest>>(
      stream: FirebaseService.instance.watchActiveSosRequests(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Could not load SOS requests: ${snapshot.error}'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final requests = snapshot.data!;
        if (requests.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Text(
                'No active SOS requests. New requests will appear here when a phone uploads them to Firestore.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: requests.length,
          itemBuilder: (context, index) =>
              _RequestCard(request: requests[index]),
        );
      },
    ),
  );
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request});

  final SosRequest request;

  @override
  Widget build(BuildContext context) {
    final locationText = request.locationAvailable
        ? '${request.latitude.toStringAsFixed(6)}, ${request.longitude.toStringAsFixed(6)}'
        : 'Location unavailable';
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFFFE5E7),
                  foregroundColor: Color(0xFFB4232E),
                  child: Icon(Icons.sos),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.patientName.isEmpty
                            ? 'Patient details unavailable'
                            : request.patientName,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '${_pretty(request.emergencyType)}  |  ${_pretty(request.status.name)}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _detail('Age', request.age > 0 ? '${request.age}' : 'Not provided'),
            _detail('Gender', _orMissing(request.gender)),
            _detail('Phone', _orMissing(request.phoneNumber)),
            _detail('Blood group', _orMissing(request.bloodGroup)),
            _detail('Allergies', _listOrMissing(request.allergies)),
            _detail('Conditions', _listOrMissing(request.conditions)),
            _detail('Message', _orMissing(request.message)),
            _detail('SOS ID', request.requestId),
            if (request.createdAt != null)
              _detail('Received', request.createdAt!.toLocal().toString()),
            _detail('Coordinates', locationText),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: request.locationAvailable
                  ? () => _openMap(context, request.latitude, request.longitude)
                  : null,
              icon: const Icon(Icons.map_outlined),
              label: const Text('View location on map'),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                if (request.status == SosStatus.pending)
                  FilledButton.tonal(
                    onPressed: () => _update(
                      context,
                      () => FirebaseService.instance.acknowledgeSosRequest(
                        request.requestId,
                        responderId: 'beacon-net-dashboard',
                      ),
                    ),
                    child: const Text('Acknowledge'),
                  ),
                if (request.status != SosStatus.resolved)
                  OutlinedButton(
                    onPressed: () => _update(
                      context,
                      () => FirebaseService.instance.resolveSosRequest(
                        request.requestId,
                      ),
                    ),
                    child: const Text('Resolve'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _detail(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 105,
          child: Text(label, style: const TextStyle(color: Colors.black54)),
        ),
        Expanded(child: SelectableText(value)),
      ],
    ),
  );

  static String _orMissing(String value) =>
      value.trim().isEmpty ? 'Not provided' : value;

  static String _listOrMissing(List<String> values) =>
      values.isEmpty ? 'None listed' : values.join(', ');

  static String _pretty(String value) {
    if (value.isEmpty) return 'Unknown';
    return value
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (part) => part.isEmpty
              ? part
              : '${part[0].toUpperCase()}${part.substring(1)}',
        )
        .join(' ');
  }

  static Future<void> _openMap(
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

  static Future<void> _update(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update this SOS: $error')),
        );
      }
    }
  }
}
