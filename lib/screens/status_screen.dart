import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../sos_packet.dart';

class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key, required this.packet});
  final SosPacket packet;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final current = state.controller.outgoingById(packet.sosId) ?? packet;
    final steps = [
      ('Sent', SosStatus.sent),
      ('Relayed', SosStatus.relayed),
      ('Received', SosStatus.received),
      ('Acknowledged', SosStatus.acknowledged),
    ];
    final active = switch (current.status) {
      SosStatus.sent => 0,
      SosStatus.relayed => 1,
      SosStatus.received => 2,
      SosStatus.acknowledged || SosStatus.resolved => 3,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('SOS status')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            current.patient.name,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          Text(
            '${current.emergencyType.name} · ${current.sosId}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 22),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: List.generate(steps.length, (index) {
                  final done = index <= active;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          CircleAvatar(
                            radius: 15,
                            backgroundColor: done
                                ? const Color(0xFF0B756E)
                                : Colors.black12,
                            child: Icon(
                              done ? Icons.check : Icons.circle_outlined,
                              size: 17,
                              color: done ? Colors.white : Colors.black54,
                            ),
                          ),
                          if (index < steps.length - 1)
                            Container(
                              width: 2,
                              height: 34,
                              color: index < active
                                  ? const Color(0xFF0B756E)
                                  : Colors.black12,
                            ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          steps[index].$1,
                          style: TextStyle(
                            fontWeight: done
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            current.status == SosStatus.acknowledged ||
                    current.status == SosStatus.resolved
                ? 'A responder acknowledged this SOS.'
                : state.controller.peerCount == 0
                ? 'Waiting for nearby devices. No delivery confirmation yet.'
                : 'Nearby peers accepted the broadcast request; this is not a delivery receipt.',
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final count = await state.controller.sendSos(
                current.copyWith(status: SosStatus.sent, hopCount: 0),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Retry queued for $count peer(s)')),
                );
              }
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Retry send'),
          ),
        ],
      ),
    );
  }
}
