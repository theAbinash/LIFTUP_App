import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:liftup/core/utils/logger.dart';

class FirestoreUser {
  final String uid;
  final String? email;
  final String? displayName;
  final String? phoneNumber;
  final String? photoUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  const FirestoreUser({
    required this.uid,
    this.email,
    this.displayName,
    this.phoneNumber,
    this.photoUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  factory FirestoreUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return FirestoreUser(
      uid: doc.id,
      email: data['email'] as String?,
      displayName: data['displayName'] as String?,
      phoneNumber: data['phoneNumber'] as String?,
      photoUrl: data['photoUrl'] as String?,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'phoneNumber': phoneNumber,
      'photoUrl': photoUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

class FirestoreService {
  final FirebaseFirestore _db;

  FirestoreService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _db.collection('users');

  Future<void> upsertUser(
    User firebaseUser, {
    String? overrideDisplayName,
  }) async {
    try {
      final docRef = _usersRef.doc(firebaseUser.uid);
      final now = DateTime.now();
      final createdAt = firebaseUser.metadata.creationTime ?? now;
      final displayName = overrideDisplayName ?? firebaseUser.displayName;

      final payload = <String, dynamic>{
        'uid': firebaseUser.uid,
        if (firebaseUser.email != null) 'email': firebaseUser.email,
        if (displayName != null && displayName.isNotEmpty)
          'displayName': displayName,
        if (firebaseUser.phoneNumber != null)
          'phoneNumber': firebaseUser.phoneNumber,
        if (firebaseUser.photoURL != null) 'photoUrl': firebaseUser.photoURL,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(now),
      };

      // Fire-and-forget so Firestore queues the write locally and syncs when
      // online without blocking auth or throwing a TimeoutException.
      unawaited(
        docRef.set(payload, SetOptions(merge: true)).catchError((Object e) {
          AppLogger.error('Firestore upsertUser failed: $e');
        }),
      );
    } catch (e) {
      AppLogger.error('Firestore upsertUser failed: $e');
    }
  }

  Future<FirestoreUser?> getUser(String uid) async {
    try {
      final doc = await _usersRef.doc(uid).get();
      if (!doc.exists) return null;
      return FirestoreUser.fromFirestore(doc);
    } catch (e) {
      try {
        final cached = await _usersRef
            .doc(uid)
            .get(const GetOptions(source: Source.cache));
        if (!cached.exists) return null;
        return FirestoreUser.fromFirestore(cached);
      } catch (_) {
        AppLogger.error('Firestore getUser failed: $e');
        return null;
      }
    }
  }

  Stream<FirestoreUser?> streamUser(String uid) {
    return _usersRef.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return FirestoreUser.fromFirestore(doc);
    });
  }

  Future<void> deleteUser(String uid) async {
    try {
      await _usersRef.doc(uid).delete();
    } catch (e) {
      AppLogger.error('Firestore deleteUser failed: $e');
    }
  }
}
