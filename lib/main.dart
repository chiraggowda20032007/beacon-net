import 'dart:async';
import 'dart:math';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'controllers/sos_controller.dart';
import 'firebase_options.dart';
import 'models/sos_packet.dart';
import 'services/gateway_sync_service.dart';
import 'services/mesh_service.dart';
import 'screens/firebase_test_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const BeaconNetApp());
}

class BeaconNetApp extends StatefulWidget {
  const BeaconNetApp({super.key});

  @override
  State<BeaconNetApp> createState() => _BeaconNetAppState();
}

class _BeaconNetAppState extends State<BeaconNetApp> {
  late final MeshService _mesh;
  late final SosController _sosController;
  late final GatewaySyncService _gatewaySync;
  bool _startingMesh = false;
  bool _meshStarted = false;
  String? _meshError;
  String? _demoMessage;

  @override
  void initState() {
    super.initState();
    _mesh = MeshService();
    _sosController = SosController(mesh: _mesh);
    _gatewaySync = GatewaySyncService(controller: _sosController);
  }

  Future<void> _startMesh() async {
    setState(() {
      _startingMesh = true;
      _meshError = null;
    });
    try {
      await _mesh.start();
      if (mounted) setState(() => _meshStarted = true);
    } catch (error) {
      if (mounted) setState(() => _meshError = error.toString());
    } finally {
      if (mounted) setState(() => _startingMesh = false);
    }
  }

  Future<void> _sendSampleSos() async {
    final now = DateTime.now();
    final randomSuffix = Random.secure().nextInt(1 << 32).toRadixString(16);
    final packet = SosPacket(
      sosId: 'demo-${now.millisecondsSinceEpoch}-$randomSuffix',
      patient: const SosPatient(
        name: 'Demo Patient',
        bloodGroup: 'O+',
        allergies: 'None (sample data)',
        conditions: 'Test request only',
        contact: '0000000000',
      ),
      emergencyType: EmergencyType.other,
      // Deliberately fixed demo coordinates; this button does not read GPS.
      location: const SosLocation(lat: 12.9716, lng: 77.5946, accuracy: 100),
      timestamp: now.millisecondsSinceEpoch,
    );

    try {
      await _gatewaySync.queueSos(packet);
      final peerCount = await _sosController.sendSos(packet);
      final pendingCount = _gatewaySync.pendingSyncCount;
      final syncStatus = pendingCount == 0
          ? 'SOS synced to Firestore.'
          : '$pendingCount SOS waiting in the local sync queue.';
      if (mounted) {
        setState(() {
          _demoMessage = peerCount == 0
              ? '$syncStatus No mesh peer accepted the sample SOS.'
              : '$syncStatus Sample SOS sent to $peerCount mesh peer(s).';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _demoMessage = 'Could not send sample SOS: $error');
      }
    }
  }

  @override
  void dispose() {
    unawaited(_disposeMeshServices());
    super.dispose();
  }

  Future<void> _disposeMeshServices() async {
    await _gatewaySync.dispose();
    _sosController.dispose();
    await _mesh.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'beacon-net',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.red),
      ),
      home: FirebaseStatusScreen(
        projectId: Firebase.app().options.projectId,
        sosController: _sosController,
        meshStarted: _meshStarted,
        startingMesh: _startingMesh,
        meshError: _meshError,
        demoMessage: _demoMessage,
        onStartMesh: defaultTargetPlatform == TargetPlatform.android
            ? _startMesh
            : null,
        onSendSampleSos: defaultTargetPlatform == TargetPlatform.android
            ? _sendSampleSos
            : null,
      ),
    );
  }
}

class FirebaseStatusScreen extends StatelessWidget {
  const FirebaseStatusScreen({
    super.key,
    required this.projectId,
    required this.sosController,
    required this.meshStarted,
    required this.startingMesh,
    required this.meshError,
    required this.demoMessage,
    required this.onStartMesh,
    required this.onSendSampleSos,
  });

  final String projectId;
  final SosController sosController;
  final bool meshStarted;
  final bool startingMesh;
  final String? meshError;
  final String? demoMessage;
  final Future<void> Function()? onStartMesh;
  final Future<void> Function()? onSendSampleSos;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('beacon-net')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_done, size: 64),
                  const SizedBox(height: 16),
                  const Text(
                    'Firebase initialized',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text('Project: $projectId'),
                  const SizedBox(height: 24),
                  if (onStartMesh != null) ...[
                    AnimatedBuilder(
                      animation: sosController,
                      builder: (context, _) {
                        final latestPacket =
                            sosController.latestOutgoing ??
                            sosController.latestIncoming;
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Mesh peers connected: ${sosController.peerCount}',
                            ),
                            if (latestPacket != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Latest SOS status: ${latestPacket.status.name}',
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: startingMesh || meshStarted
                          ? null
                          : onStartMesh,
                      icon: const Icon(Icons.wifi_tethering),
                      label: Text(
                        startingMesh
                            ? 'Starting mesh...'
                            : meshStarted
                            ? 'Mesh is running'
                            : 'Start mesh gateway',
                      ),
                    ),
                    if (meshError != null) ...[
                      const SizedBox(height: 8),
                      Text(meshError!, style: TextStyle(color: Colors.red)),
                    ],
                    if (onSendSampleSos != null) ...[
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: meshStarted ? onSendSampleSos : null,
                        icon: const Icon(Icons.sos),
                        label: const Text('Send sample SOS'),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Test-only patient details and fixed demo coordinates.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12),
                      ),
                      if (demoMessage != null) ...[
                        const SizedBox(height: 8),
                        Text(demoMessage!, textAlign: TextAlign.center),
                      ],
                    ],
                    const SizedBox(height: 16),
                  ],
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const FirebaseTestScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.storage),
                    label: const Text('Open Firestore test'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
