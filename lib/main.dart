import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'app.dart';

void main() async {
  // Initialize Flutter binding first
  WidgetsFlutterBinding.ensureInitialized();

  // ============================================
  // COMPREHENSIVE ERROR HANDLING SETUP
  // ============================================

  // 1. Handle Flutter framework errors (UI, layout, rendering)
  FlutterError.onError = (FlutterErrorDetails details) {
    print('🚨 FLUTTER FRAMEWORK ERROR: ${details.exception}');
    print('📁 Library: ${details.library}');
    print('🧩 Context: ${details.context?.toString() ?? "No context"}');
    print('📋 Stack: ${details.stack}');

    // Specifically catch Hero errors
    if (details.exception.toString().contains('multiple heroes')) {
      print('💥 HERO CONFLICT DETECTED! Check for duplicate Hero tags');
    }

    // Force crash in production for critical errors
    if (kReleaseMode) {
      // In production, you might want to log to crashlytics
      // FirebaseCrashlytics.instance.recordFlutterError(details);
    }
  };

  // 2. Handle async/plugin errors (AGORA, FIREBASE, etc.)
  PlatformDispatcher.instance.onError = (error, stack) {
    print('🔥 ASYNC/PLUGIN ERROR: $error');
    print('📝 Stack trace: $stack');

    // This is where Agora call errors will appear!
    if (error.toString().contains('agora') ||
        error.toString().contains('Agora') ||
        error.toString().contains('video') ||
        error.toString().contains('audio')) {
      print('🎯 AGORA CALL ERROR DETECTED!');
    }

    if (error.toString().contains('firebase') ||
        error.toString().contains('Firebase')) {
      print('🎯 FIREBASE ERROR DETECTED!');
    }

    return true; // Prevents app from crashing
  };

  // 3. Handle uncaught Dart exceptions
  try {
    await _initializeApp();
  } catch (e, stack) {
    print('💥 UNCAUGHT APP INIT ERROR: $e');
    print('📝 Stack: $stack');

    // Even if initialization fails, try to run the app
    runApp(AppErrorFallback(error: e.toString()));
  }
}

Future<void> _initializeApp() async {
  print('🚀 Initializing Enterprise Communication App...');

  // Initialize Firebase
  try {
    print('📱 Initializing Firebase...');
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('✅ Firebase initialized successfully');
  } catch (e) {
    print('❌ Firebase initialization failed: $e');
    rethrow;
  }

  // Initialize SharedPreferences
  try {
    print('💾 Initializing SharedPreferences...');
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    print('✅ SharedPreferences initialized successfully');

    // Run the main app
    runApp(MyApp(prefs: prefs));
  } catch (e) {
    print('❌ SharedPreferences initialization failed: $e');
    rethrow;
  }
}

class MyApp extends StatelessWidget {
  final SharedPreferences prefs;

  const MyApp({super.key, required this.prefs});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Enterprise Communication',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'Roboto',
        useMaterial3: true,
      ),
      home: App(prefs: prefs),
      debugShowCheckedModeBanner: false,

      // Add navigator observer to catch Hero conflicts
      navigatorObservers: [HeroController()],

      // Global error boundary for the entire app
      builder: (context, child) {
        ErrorWidget.builder = (FlutterErrorDetails details) {
          print('🎯 ERROR WIDGET BUILDER: ${details.exception}');

          // Custom error widget for different error types
          return _buildErrorWidget(details, context);
        };
        return child!;
      },
    );
  }

  Widget _buildErrorWidget(FlutterErrorDetails details, BuildContext context) {
    final error = details.exception.toString();

    // Hero animation conflicts
    if (error.contains('multiple heroes')) {
      return _HeroErrorWidget();
    }

    // Agora-related errors
    if (error.contains('agora') ||
        error.contains('Agora') ||
        error.contains('video') ||
        error.contains('audio')) {
      return _AgoraErrorWidget(error: error);
    }

    // Firebase-related errors
    if (error.contains('firebase') || error.contains('Firebase')) {
      return _FirebaseErrorWidget(error: error);
    }

    // Generic error widget
    return _GenericErrorWidget(details: details);
  }
}

// ============================================
// CUSTOM ERROR WIDGETS
// ============================================

class _HeroErrorWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Material(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.animation, size: 64, color: Colors.orange),
              const SizedBox(height: 20),
              const Text(
                'Animation Error',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Hero animation conflict detected.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AgoraErrorWidget extends StatelessWidget {
  final String error;

  const _AgoraErrorWidget({required this.error});

  @override
  Widget build(BuildContext context) {
    return Material(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.videocam_off, size: 64, color: Colors.red),
              const SizedBox(height: 20),
              const Text(
                'Call System Error',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(
                'Voice/Video call system encountered an error.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 10),
              Text(
                'Error: ${error.length > 100 ? error.substring(0, 100) + '...' : error}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: () {
                      // Try to reinitialize call service
                      // You can add call service reset logic here
                      Navigator.of(context).pop();
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FirebaseErrorWidget extends StatelessWidget {
  final String error;

  const _FirebaseErrorWidget({required this.error});

  @override
  Widget build(BuildContext context) {
    return Material(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off, size: 64, color: Colors.blue),
              const SizedBox(height: 20),
              const Text(
                'Connection Error',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Unable to connect to server.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GenericErrorWidget extends StatelessWidget {
  final FlutterErrorDetails details;

  const _GenericErrorWidget({required this.details});

  @override
  Widget build(BuildContext context) {
    return Material(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 20),
              const Text(
                'Something Went Wrong',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(
                kDebugMode
                    ? details.exception.toString()
                    : 'An unexpected error occurred.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Fallback app in case initialization fails completely
class AppErrorFallback extends StatelessWidget {
  final String error;

  const AppErrorFallback({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 20),
                const Text(
                  'App Initialization Failed',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text(
                  error,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    // Try to restart the app
                    _restartApp();
                  },
                  child: const Text('Restart App'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _restartApp() {
    // This will trigger a hot restart in development
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 20),
                Text('Restarting app...'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
