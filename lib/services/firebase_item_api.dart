import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cmsc23/services/firebase_auth_api.dart';
import '../models/item_model.dart';

class FirebaseItemAPI {
  static final FirebaseFirestore db = FirebaseFirestore.instance;

  Future<String?> addItem(ItemModel item) async {
    try {
      await db.collection('items').add(item.toMap());
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Stream<List<ItemModel>> getItems() {
    final String uid = FirebaseAuthAPI.auth.currentUser!.uid;

    return db
        .collection('items')
        .orderBy('postedAt', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ItemModel.fromMap(doc.data(), doc.id))
              .where(
                (item) =>
                    item.ownerId != uid &&
                    item.status != 'reserved' &&
                    item.status != 'pending' &&
                    item.status != 'completed',
              )
              .toList(),
        );
  }

  Stream<List<ItemModel>> getItemsByOwner(String ownerId) {
    return db
        .collection('items')
        .where('ownerId', isEqualTo: ownerId)
        .orderBy('postedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ItemModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  /// Items that the current user has claimed (pending or reserved).
  Stream<List<ItemModel>> getClaimedItems(String uid) {
    return db
        .collection('items')
        .where('claimerId', isEqualTo: uid)
        .where('status', whereIn: ['pending', 'reserved'])
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ItemModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  /// Items the current user owns that have been requested or reserved.
  Stream<List<ItemModel>> getMyReservedItems(String uid) {
    return db
        .collection('items')
        .where('ownerId', isEqualTo: uid)
        .where('status', whereIn: ['pending', 'reserved'])
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ItemModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Future<String?> updateItem(String itemId, Map<String, dynamic> fields) async {
    try {
      await db.collection('items').doc(itemId).update(fields);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Receiver requests an item — sets status to 'pending'.
  Future<String?> claimItem(String itemId, String claimerId) async {
    try {
      await db.runTransaction((txn) async {
        final ref = db.collection('items').doc(itemId);
        final snap = await txn.get(ref);
        final currentStatus = snap.data()?['status'] ?? 'available';

        if (currentStatus != 'available') {
          throw Exception('Item is no longer available.');
        }

        txn.update(ref, {'claimerId': claimerId, 'status': 'pending'});
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Owner accepts the request — sets status to 'reserved'.
  Future<String?> acceptClaim(String itemId, DateTime meetupTime) async {
    try {
      await db.runTransaction((txn) async {
        final itemRef = db.collection('items').doc(itemId);
        txn.update(itemRef, {
          'status': 'reserved',
          'meetupTime': meetupTime.toIso8601String(),
        });
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Owner rejects the request — clears claimer and sets back to 'available'.
  Future<String?> rejectClaim(String itemId) async {
    try {
      await db.collection('items').doc(itemId).update({
        'claimerId': null,
        'status': 'available',
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deleteItem(String itemId) async {
    try {
      await db.collection('items').doc(itemId).delete();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // Receiver scans item and completes transaction - set status to 'completed'.
  Future<String?> completeTransaction(String itemId) async {
    try {
      await db.runTransaction((txn) async {
        final itemRef = db.collection('items').doc(itemId);
        final itemSnap = await txn.get(itemRef);
        final ownerId = itemSnap.data()?['ownerId'];

        txn.update(itemRef, {'status': 'completed'});

        if (ownerId != null) {
          final userRef = db.collection('users').doc(ownerId);
          txn.update(userRef, {'sharedAmount': FieldValue.increment(1)});
        }
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}
