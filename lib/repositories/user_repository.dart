import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../models/user_model.dart';

class UserRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  DocumentReference<Map<String, dynamic>> _doc(String uid) => _db.collection('users').doc(uid);

  Stream<AppUser?> watchUser(String uid) {
    return _doc(uid).snapshots().map((s) => s.exists ? AppUser.fromFirestore(s) : null);
  }

  /// Creates the profile doc on first sign-in; never overwrites an existing one.
  Future<void> ensureUserDoc(User user) async {
    final ref = _doc(user.uid);
    if ((await ref.get()).exists) return;
    final now = DateTime.now();
    await ref.set(AppUser(
      uid: user.uid,
      displayName: user.displayName ?? '',
      email: user.email ?? '',
      photoURL: user.photoURL ?? '',
      createdAt: now,
      lastActive: now,
      verified: user.emailVerified, // true for Google sign-in, false for fresh email registration
    ).toMap());
  }

  /// Re-reads the Auth user and mirrors emailVerified into users/{uid}.verified.
  /// Also refreshes the ID token so Firestore rules (token.email_verified) see the change.
  /// Returns the current verified state.
  Future<bool> syncVerified() async {
    final auth = FirebaseAuth.instance;
    await auth.currentUser?.reload();
    final user = auth.currentUser;
    if (user == null || !user.emailVerified) return false;
    await user.getIdToken(true);
    final ref = _doc(user.uid);
    final snap = await ref.get();
    if (snap.exists && snap.data()?['verified'] != true) await ref.update({'verified': true});
    return true;
  }

  Future<void> updateProfile(
    String uid, {
    required String displayName,
    required String gender,
    required int age,
    required List<String> sports,
    String? photoURL,
  }) {
    return _doc(uid).update({
      'displayName': displayName,
      'gender': gender,
      'age': age,
      'sports': sports,
      'photoURL': ?photoURL,
      'lastActive': FieldValue.serverTimestamp(),
    });
  }

  Future<void> toggleInterested(String uid, String eventId, {required bool on}) =>
      _doc(uid).update({'interestedEvents': on ? FieldValue.arrayUnion([eventId]) : FieldValue.arrayRemove([eventId])});

  /// Profiles by uid (missing ones are skipped); chunks of 30 because of the whereIn limit.
  Future<Map<String, AppUser>> getUsers(List<String> uids) async {
    final out = <String, AppUser>{};
    for (var i = 0; i < uids.length; i += 30) {
      final snap = await _db.collection('users').where(FieldPath.documentId, whereIn: uids.sublist(i, (i + 30).clamp(0, uids.length))).get();
      for (final d in snap.docs) {
        out[d.id] = AppUser.fromFirestore(d);
      }
    }
    return out;
  }

  /// Uploads to users/{uid}/avatar.jpg and returns the download URL.
  Future<String> uploadAvatar(String uid, XFile file) async {
    final ref = _storage.ref('users/$uid/avatar.jpg');
    await ref.putData(await file.readAsBytes(), SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
  }
}
