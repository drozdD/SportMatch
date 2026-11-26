import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  // Android picks the web client ID (default_web_client_id) from google-services.json.
  await GoogleSignIn.instance.initialize();
  runApp(const ProviderScope(child: SportMatchApp()));
}