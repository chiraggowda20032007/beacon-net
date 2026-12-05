import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'screens/firebase_test_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const BeaconNetApp());
}

class BeaconNetApp extends StatelessWidget {
  const BeaconNetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'beacon-net',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.red),
      ),
      home: FirebaseStatusScreen(projectId: Firebase.app().options.projectId),
    );
  }
}

class FirebaseStatusScreen extends StatelessWidget {
  const FirebaseStatusScreen({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('beacon-net')),
      body: Center(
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
    );
  }
}
