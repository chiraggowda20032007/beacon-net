import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../sos_packet.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenAlert,
    required this.onOpenStatus,
    required this.onAcknowledge,
  });

  final void Function(SosPacket packet) onOpenAlert;
  final void Function(SosPacket packet) onOpenStatus;
  final Future<int> Function(SosPacket packet) onAcknowledge;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final latest = state.controller.latestOutgoing;
    final incoming = state.controller.latestIncoming;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beacon Net'),
        actions: [
          IconButton(
            tooltip: 'Restart nearby mesh',
            onPressed: state.meshStarting ? null : state.startMesh,
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          const Text(
            'Emergency support,\nwithin reach.',
            style: TextStyle(
              fontSize: 30,
              height: 1.1,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            'Choose an emergency type, then alert nearby Beacon Net devices.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Icon(
                    Icons.wifi_tethering,
                    color:
                        state.meshMessage?.startsWith('Mesh could not start') ==
                            true
                        ? Colors.orange.shade800
                        : const Color(0xFF0B756E),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${state.controller.peerCount} devices nearby',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          state.meshMessage ?? 'Starting offline mesh…',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (state.meshStarting)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 23),
          const Text(
            'What kind of emergency?',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: EmergencyType.values
                .map(
                  (type) => ChoiceChip(
                    label: Text(_label(type)),
                    selected: state.selectedEmergency == type,
                    onSelected: (_) => state.selectEmergency(type),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 22),
          Center(
            child: Semantics(
              button: true,
              label: 'Send emergency SOS',
              child: SizedBox(
                width: 218,
                height: 218,
                child: ElevatedButton(
                  onPressed: () async {
                    try {
                      final packet = await state.sendSos();
                      if (context.mounted) onOpenAlert(packet);
                    } catch (error) {
                      if (context.mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Could not create SOS: $error'),
                          ),
                        );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    shape: const CircleBorder(),
                    backgroundColor: const Color(0xFFB4232E),
                    foregroundColor: Colors.white,
                    elevation: 3,
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.sos, size: 54),
                      SizedBox(height: 4),
                      Text(
                        'SEND SOS',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Tap to alert nearby devices',
                        style: TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 23),
          if (latest != null)
            Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.outgoing_mail)),
                title: const Text('Latest SOS'),
                subtitle: Text(
                  '${_label(latest.emergencyType)} \u00B7 ${latest.status.name}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => onOpenStatus(latest),
              ),
            ),
          if (incoming != null) ...[
            const SizedBox(height: 8),
            Card(
              color: const Color(0xFFE2F3F0),
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.sos)),
                title: Text('Incoming SOS · ${incoming.patient.name}'),
                subtitle: Text(
                  '${incoming.emergencyType.name} · ${incoming.status.name}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => onOpenAlert(incoming),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final accepted = await onAcknowledge(incoming);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Acknowledgement queued for $accepted peer(s)',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Acknowledge incoming SOS'),
            ),
          ],
        ],
      ),
    );
  }

  static String _label(EmergencyType type) => switch (type) {
    EmergencyType.cardiac => 'Cardiac',
    EmergencyType.accident => 'Accident',
    EmergencyType.pregnancy => 'Pregnancy',
    EmergencyType.other => 'Other',
  };
}
