import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import 'alert_screen.dart';
import 'status_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final history = state.history;
    return Scaffold(
      appBar: AppBar(title: const Text('SOS history')),
      body: history.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.inbox_outlined, size: 52, color: Colors.black38),
                    SizedBox(height: 12),
                    Text(
                      'No SOS requests yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text('Requests you create or receive appear here.'),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: history.length,
              separatorBuilder: (_, _) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                final packet = history[index];
                final outgoing =
                    state.controller.outgoingById(packet.sosId) != null;
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: outgoing
                          ? const Color(0xFFFCE8E8)
                          : const Color(0xFFE2F3F0),
                      child: Icon(
                        outgoing ? Icons.outgoing_mail : Icons.sos,
                        color: outgoing
                            ? const Color(0xFFB4232E)
                            : const Color(0xFF0B756E),
                      ),
                    ),
                    title: Text(packet.patient.name),
                    subtitle: Text(
                      '${packet.emergencyType.name} · ${_time(context, packet.timestamp)}\n${packet.status.name} · ${outgoing ? 'Sent' : 'Received'}',
                      maxLines: 2,
                    ),
                    isThreeLine: true,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => outgoing
                            ? StatusScreen(packet: packet)
                            : AlertScreen(packet: packet, isIncoming: true),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  static String _time(BuildContext context, int timestamp) =>
      MaterialLocalizations.of(context)
          .formatMediumDate(DateTime.fromMillisecondsSinceEpoch(timestamp));
}
