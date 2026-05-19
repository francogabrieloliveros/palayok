import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class FirebaseAuthAPI {
  static final FirebaseAuth auth = FirebaseAuth.instance;
  static final FirebaseFirestore db = FirebaseFirestore.instance;

  Stream<User?> getUser() {
    return auth.authStateChanges();
  }

  Future<String?> signIn(String email, String password) async {
    try {
      await auth.signInWithEmailAndPassword(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'invalid-email') {
        return 'No user found for that email.';
      } else if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return 'Wrong email or password provided.';
      }
      return e.message;
    } catch (e) {
      return 'An unknown error occurred.';
    }
  }

  Future<String?> signUp(
    String email,
    String password,
    String username,
    int range,
    List<String> preferences,
    double? latitude,
    double? longitude,
    bool isVerified,
  ) async {
    try {
      UserCredential userCredential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        UserModel newUser = UserModel(
          uid: userCredential.user!.uid,
          username: username,
          email: email,
          range: range,
          preferences: preferences,
          latitude: latitude,
          longitude: longitude,
          isVerified: isVerified,
        );
        await db
            .collection('users')
            .doc(userCredential.user!.uid)
            .set(newUser.toMap());
      }
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') {
        return 'The password provided is too weak.';
      } else if (e.code == 'email-already-in-use') {
        return 'An account already exists for that email.';
      }
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> signOut() async {
    try {
      final uid = auth.currentUser?.uid;
      if (uid != null) {
        await db.collection('users').doc(uid).update({
          'fcmToken': FieldValue.delete(),
        });
      }
    } catch (e) {
      // Silent catch to ensure signOut still proceeds even if network/db update fails
    }
    await auth.signOut();
  }

  Future<String?> getUsername(String uid) async {
    try {
      final doc = await db.collection('users').doc(uid).get();
      return doc.data()?['username'];
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> getCurrentUserInfo(String uid) async {
    try {
      final doc = await db.collection('users').doc(uid).get();
      return doc.data();
    } catch (e) {
      return null;
    }
  }

  Future<String?> updateUserProfile(
    String uid,
    Map<String, dynamic> data,
  ) async {
    try {
      await db.collection('users').doc(uid).update(data);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Stream<List<UserModel>> getLeaderboard() {
    return db
        .collection('users')
        .orderBy('sharedAmount', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => UserModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }
}
