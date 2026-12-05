import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/sos_request.dart';
import '../services/firebase_service.dart';

class FirebaseTestScreen extends StatefulWidget {
  const FirebaseTestScreen({super.key});

  @override
  State<FirebaseTestScreen> createState() => _FirebaseTestScreenState();
}

class _FirebaseTestScreenState extends State<FirebaseTestScreen> {
  final FirebaseService _firebaseService = FirebaseService.instance;

  StreamSubscription<SosRequest?>? _statusSubscription;
  String? _requestId;
  SosRequest? _request;
  String _activity = 'Create a dummy request to begin.';
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    unawaited(_statusSubscription?.cancel());
    super.dispose();
  }

  Future<void> _runAction(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await action();
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _createDummyRequest() async {
    await _runAction(() async {
      final requestId = await _firebaseService.createSosRequest({
        'patientId': 'TEST-ONLY',
        'patientName': 'TEST PATIENT - NOT REAL',
        'bloodGroup': 'Unknown - test data',
        'allergies': <String>[],
        'conditions': <String>[],
        'emergencyContact': <String, String>{'note': 'TEST DATA ONLY'},
        'latitude': 0.0,
        'longitude': 0.0,
        'message': 'TEST ONLY - dummy SOS request. Not an emergency.',
      });

      await _statusSubscription?.cancel();
      if (!mounted) {
        return;
      }

      setState(() {
        _requestId = requestId;
        _activity = 'Created dummy request.';
      });

      _statusSubscription = _firebaseService
          .watchSosRequest(requestId)
          .listen(
            (request) {
              if (!mounted) {
                return;
              }
              setState(() {
                _request = request;
                _activity = 'Live listener received an update.';
              });
            },
            onError: (Object error) {
              if (!mounted) {
                return;
              }
              setState(() => _error = 'Live listener error: $error');
            },
          );

      final savedRequest = await _firebaseService.getSosRequest(requestId);
      if (mounted) {
        setState(() {
          _request = savedRequest;
          _activity = 'Created and read the dummy request.';
        });
      }
    });
  }

  Future<void> _readRequest() async {
    final requestId = _requestId;
    if (requestId == null) {
      return;
    }

    await _runAction(() async {
      final request = await _firebaseService.getSosRequest(requestId);
      if (mounted) {
        setState(() {
          _request = request;
          _activity = request == null
              ? 'No document exists for this ID.'
              : 'Read the request from Firestore.';
        });
      }
    });
  }

  Future<void> _acknowledgeRequest() async {
    final requestId = _requestId;
    if (requestId == null) {
      return;
    }

    await _runAction(() async {
      await _firebaseService.acknowledgeSosRequest(
        requestId,
        responderId: 'TEST-ONLY-RESPONDER',
      );
      if (mounted) {
        setState(() => _activity = 'Sent an acknowledgement update.');
      }
    });
  }

  Future<void> _resolveRequest() async {
    final requestId = _requestId;
    if (requestId == null) {
      return;
    }

    await _runAction(() async {
      await _firebaseService.resolveSosRequest(requestId);
      if (mounted) {
        setState(() => _activity = 'Sent a resolved update.');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final request = _request;

    return Scaffold(
      appBar: AppBar(title: const Text('Firestore connection test')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Dummy data only. Do not enter real patient or emergency data.',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(_activity),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _busy ? null : _createDummyRequest,
                  icon: const Icon(Icons.add_alert),
                  label: const Text('Create dummy request'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy || _requestId == null ? null : _readRequest,
                  icon: const Icon(Icons.download),
                  label: const Text('Read request'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy || request?.status != SosStatus.pending
                      ? null
                      : _acknowledgeRequest,
                  icon: const Icon(Icons.check),
                  label: const Text('Acknowledge'),
                ),
                OutlinedButton.icon(
                  onPressed:
                      _busy ||
                          request == null ||
                          request.status == SosStatus.resolved
                      ? null
                      : _resolveRequest,
                  icon: const Icon(Icons.done_all),
                  label: const Text('Resolve'),
                ),
              ],
            ),
            if (_busy) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              SelectableText('Error: $_error'),
            ],
            const SizedBox(height: 24),
            const Text(
              'Latest Firestore data',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SelectableText('Document ID: ${_requestId ?? 'not created'}'),
            Text('Live status: ${request?.status.name ?? 'waiting'}'),
            if (request?.createdAt != null)
              Text('Created at: ${request!.createdAt!.toLocal()}'),
            if (request?.acknowledgedBy != null)
              Text('Acknowledged by: ${request!.acknowledgedBy}'),
          ],
        ),
      ),
    );
  }
}
