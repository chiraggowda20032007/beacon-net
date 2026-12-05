import 'dart:async';
import 'dart:math';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'controllers/sos_controller.dart';
import 'firebase_options.dart';
import 'models/sos_packet.dart';
import 'screens/dashboard_screen.dart';
import 'screens/register_screen.dart';
import 'services/gateway_sync_service.dart';
import 'services/location_service.dart';
import 'services/mesh_service.dart';
import 'storage_service.dart';
import 'user_profile.dart';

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
  final _storage = StorageService();
  final _location = LocationService();
  late final MeshService _mesh;
  late final SosController _controller;
  late final GatewaySyncService _gateway;

  UserProfile? _profile;
  EmergencyType? _selectedEmergency;
  bool _loadingProfile = true;
  bool _meshStarting = false;
  bool _meshStarted = false;
  bool _sendingSos = false;
  String? _meshError;
  String? _sendMessage;

  @override
  void initState() {
    super.initState();
    _mesh = MeshService();
    _controller = SosController(mesh: _mesh);
    _gateway = GatewaySyncService(controller: _controller);
    unawaited(_loadProfileAndStartMesh());
  }

  Future<void> _loadProfileAndStartMesh() async {
    try {
      final profile = await _storage.loadProfile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _loadingProfile = false;
      });
      if (profile != null) unawaited(_startMesh());
    } catch (error) {
      if (mounted) {
        setState(() {
          _loadingProfile = false;
          _meshError = 'Could not load the saved patient profile: $error';
        });
      }
    }
  }

  Future<void> _saveProfile(UserProfile profile) async {
    await _storage.saveProfile(profile);
    if (!mounted) return;
    setState(() => _profile = profile);
    if (!_meshStarted) unawaited(_startMesh());
  }

  Future<void> _startMesh() async {
    if (_meshStarted || _meshStarting || !mounted) return;
    setState(() {
      _meshStarting = true;
      _meshError = null;
    });
    try {
      if (defaultTargetPlatform != TargetPlatform.android) {
        throw UnsupportedError('Nearby SOS mesh currently requires Android.');
      }
      await _mesh.start();
      if (mounted) setState(() => _meshStarted = true);
    } catch (error) {
      if (mounted) setState(() => _meshError = error.toString());
    } finally {
      if (mounted) setState(() => _meshStarting = false);
    }
  }

  Future<void> _sendSos() async {
    final profile = _profile;
    if (profile == null || _sendingSos) return;
    setState(() {
      _sendingSos = true;
      _sendMessage = null;
    });

    try {
      SosLocation location;
      String? locationWarning;
      try {
        location = await _location.currentLocation();
      } catch (error) {
        if (!mounted) return;
        final sendWithoutLocation = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Location unavailable'),
            content: Text(
              'Beacon-NET could not get your location ($error). Send the SOS without coordinates?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Send SOS'),
              ),
            ],
          ),
        );
        if (sendWithoutLocation != true) return;
        location = const SosLocation(
          lat: 0,
          lng: 0,
          accuracy: 0,
          available: false,
        );
        locationWarning = 'SOS sent without location coordinates.';
      }

      final now = DateTime.now();
      final packet = SosPacket(
        sosId:
            'sos-${now.millisecondsSinceEpoch}-${Random.secure().nextInt(1 << 32).toRadixString(16)}',
        patient: profile.toSosPatient(),
        emergencyType: _selectedEmergency ?? EmergencyType.unspecified,
        location: location,
        timestamp: now.millisecondsSinceEpoch,
      );
      await _gateway.queueSos(packet);
      final peersReached = await _controller.sendSos(packet);
      final pending = _gateway.pendingSyncCount;
      if (mounted) {
        setState(() {
          _sendMessage =
              locationWarning ??
              (pending > 0
                  ? 'SOS saved on this phone. Waiting for an internet connection to sync.'
                  : 'SOS sent. Firestore sync complete.');
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              peersReached > 0
                  ? 'SOS accepted by $peersReached nearby device(s). ${locationWarning ?? ''}'
                  : 'No nearby device accepted the SOS. ${locationWarning ?? ''}',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _sendMessage = 'Could not send SOS: $error');
      }
    } finally {
      if (mounted) setState(() => _sendingSos = false);
    }
  }

  Future<void> _editProfile() async {
    final current = _profile;
    if (current == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            RegisterScreen(initialProfile: current, onSaved: _saveProfile),
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_disposeServices());
    super.dispose();
  }

  Future<void> _disposeServices() async {
    await _gateway.dispose();
    _controller.dispose();
    await _mesh.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Beacon-NET',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFB4232E)),
      scaffoldBackgroundColor: const Color(0xFFFFF9F8),
      useMaterial3: true,
    ),
    home: _loadingProfile
        ? const Scaffold(body: Center(child: CircularProgressIndicator()))
        : _profile == null
        ? RegisterScreen(onSaved: _saveProfile)
        : _buildHome(),
  );

  Widget _buildHome() => Scaffold(
    appBar: AppBar(
      title: const Text('Beacon-NET'),
      actions: [
        IconButton(
          tooltip: 'SOS dashboard',
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(builder: (_) => const DashboardScreen()),
          ),
          icon: const Icon(Icons.dashboard_outlined),
        ),
        IconButton(
          tooltip: 'Edit patient profile',
          onPressed: _editProfile,
          icon: const Icon(Icons.person_outline),
        ),
      ],
    ),
    body: SafeArea(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final outgoing = _controller.latestOutgoing;
          final incoming = _controller.latestIncoming;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
            children: [
              const Text(
                'Emergency help,\nwithin reach.',
                style: TextStyle(
                  fontSize: 30,
                  height: 1.08,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Send an SOS to nearby Beacon-NET phones.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              _meshCard(),
              const SizedBox(height: 24),
              const Text(
                'Emergency type (optional)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: EmergencyType.values.map((type) {
                  return ChoiceChip(
                    label: Text(_emergencyLabel(type)),
                    selected: _selectedEmergency == type,
                    onSelected: (selected) => setState(
                      () => _selectedEmergency = selected ? type : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 22),
              Center(
                child: SizedBox(
                  width: 220,
                  height: 220,
                  child: ElevatedButton(
                    onPressed: _sendingSos ? null : _sendSos,
                    style: ElevatedButton.styleFrom(
                      shape: const CircleBorder(),
                      backgroundColor: const Color(0xFFB4232E),
                      foregroundColor: Colors.white,
                      elevation: 5,
                    ),
                    child: _sendingSos
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.sos, size: 58),
                              SizedBox(height: 4),
                              Text(
                                'SEND SOS',
                                style: TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text('Alert nearby phones'),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Your saved profile and current location are included.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
              if (_sendMessage != null) ...[
                const SizedBox(height: 8),
                Text(_sendMessage!, textAlign: TextAlign.center),
              ],
              const SizedBox(height: 22),
              Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(_profile!.name),
                  subtitle: Text(
                    '${_profile!.age} years  |  ${_profile!.gender}  |  ${_profile!.bloodGroup}\n${_profile!.phoneNumber}',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: _editProfile,
                ),
              ),
              if (outgoing != null) ...[
                const SizedBox(height: 10),
                _packetCard('Latest SOS sent', outgoing),
              ],
              if (incoming != null) ...[
                const SizedBox(height: 10),
                _packetCard('Latest SOS received', incoming),
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    final sent = await _controller.acknowledge(incoming);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Acknowledgement sent to $sent peer(s).'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Acknowledge incoming SOS'),
                ),
              ],
            ],
          );
        },
      ),
    ),
  );

  Widget _meshCard() => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(
            _meshStarted ? Icons.wifi_tethering : Icons.wifi_tethering_off,
            color: _meshError == null ? const Color(0xFF0B756E) : Colors.orange,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_controller.peerCount} nearby peer(s)',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  _meshError ??
                      (_meshStarting
                          ? 'Starting mesh and requesting permissions...'
                          : _meshStarted
                          ? 'Mesh is running automatically.'
                          : 'Mesh is not running.'),
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          if (_meshStarting)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else if (!_meshStarted)
            IconButton(
              tooltip: 'Retry mesh startup',
              onPressed: _startMesh,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
    ),
  );

  Widget _packetCard(String title, SosPacket packet) => Card(
    child: ListTile(
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFFFE5E7),
        foregroundColor: Color(0xFFB4232E),
        child: Icon(Icons.sos),
      ),
      title: Text(title),
      subtitle: Text(
        '${packet.patient.name}  |  ${_emergencyLabel(packet.emergencyType)}\nStatus: ${packet.status.name}  |  ${packet.location.available ? '${packet.location.lat.toStringAsFixed(5)}, ${packet.location.lng.toStringAsFixed(5)}' : 'Location unavailable'}',
      ),
      isThreeLine: true,
      onTap: () => Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => _PacketDetailsScreen(packet: packet),
        ),
      ),
    ),
  );

  static String _emergencyLabel(EmergencyType type) => switch (type) {
    EmergencyType.unspecified => 'Not specified',
    EmergencyType.cardiac => 'Cardiac',
    EmergencyType.accident => 'Accident',
    EmergencyType.pregnancy => 'Pregnancy',
    EmergencyType.other => 'Other',
  };
}

class _PacketDetailsScreen extends StatelessWidget {
  const _PacketDetailsScreen({required this.packet});

  final SosPacket packet;

  @override
  Widget build(BuildContext context) {
    final patient = packet.patient;
    final loc = packet.location;
    return Scaffold(
      appBar: AppBar(title: const Text('SOS details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            patient.name,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          _detail(
            'Emergency',
            _BeaconNetAppState._emergencyLabel(packet.emergencyType),
          ),
          _detail('Status', packet.status.name),
          _detail('Age', patient.age > 0 ? '${patient.age}' : 'Not provided'),
          _detail(
            'Gender',
            patient.gender.isEmpty ? 'Not provided' : patient.gender,
          ),
          _detail('Phone', patient.phoneNumber),
          _detail('Blood group', patient.bloodGroup),
          _detail('Allergies', patient.allergies),
          _detail('Conditions', patient.conditions),
          _detail(
            'Coordinates',
            loc.available
                ? '${loc.lat.toStringAsFixed(6)}, ${loc.lng.toStringAsFixed(6)} (accuracy about ${loc.accuracy.toStringAsFixed(0)} m)'
                : 'Location unavailable',
          ),
          if (loc.available) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () async {
                try {
                  await LocationService().openMap(loc.lat, loc.lng);
                } catch (error) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not open a map app: $error')),
                  );
                }
              },
              icon: const Icon(Icons.map_outlined),
              label: const Text('View location on map'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detail(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 120, child: Text(label)),
        Expanded(child: SelectableText(value.isEmpty ? 'Not provided' : value)),
      ],
    ),
  );
}
