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
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ItemModel.fromMap(doc.data(), doc.id))
              .where(
                (item) => (item.ownerId != uid && item.status != 'reserved'),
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

  Future<String?> updateItem(String itemId, Map<String, dynamic> fields) async {
    try {
      await db.collection('items').doc(itemId).update(fields);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> claimItem(String itemId, String claimerId) async {
    try {
      await db.collection('items').doc(itemId).update({
        'claimerId': claimerId,
        'status': 'reserved',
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
}
