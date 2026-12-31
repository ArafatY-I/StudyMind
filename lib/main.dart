import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/firebase_config.dart';
import 'core/theme/theme_controller.dart';
import 'features/auth/data/demo_auth_repository.dart';
import 'features/auth/data/firebase_auth_repository.dart';
import 'features/auth/data/firestore_profile_repository.dart';
import 'features/auth/presentation/auth_providers.dart';
import 'features/feedback/data/firestore_feedback_sender.dart';
import 'features/feedback/presentation/feedback_card.dart';
import 'features/library/data/firestore_metadata_store.dart';
import 'features/library/presentation/library_providers.dart';
import 'features/study/data/firestore_study_cloud.dart';
import 'features/study/presentation/study_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await pdfrxFlutterInitialize(); // Thumbnails use the engine directly.
    if (!kIsWeb) Hive.init((await getApplicationSupportDirectory()).path);
    final prefs = await SharedPreferences.getInstance();
    if (FirebaseConfig.isConfigured) {
      await Firebase.initializeApp(options: FirebaseConfig.options);
      // Keeps unsynced changes through a reload, also in the browser.
      FirebaseFirestore.instance.settings =
          const Settings(persistenceEnabled: true);
    }
    runApp(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          if (FirebaseConfig.isConfigured) ...[
            authRepositoryProvider.overrideWithValue(
              FirebaseAuthRepository(FirebaseAuth.instance),
            ),
            profileRepositoryProvider.overrideWithValue(
              FirestoreProfileRepository(),
            ),
            metadataStoreFactoryProvider
                .overrideWithValue(FirestoreMetadataStore.new),
            feedbackSenderProvider
                .overrideWithValue(FirestoreFeedbackSender()),
            studyCloudFactoryProvider
                .overrideWithValue(FirestoreStudyCloud.new),
          ] else
            authRepositoryProvider.overrideWithValue(DemoAuthRepository()),
        ],
        child: const StudyMindApp(),
      ),
    );
  } catch (error) {
    runApp(StartupErrorApp(message: '$error'));
  }
}
