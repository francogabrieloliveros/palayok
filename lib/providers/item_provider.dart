import 'package:flutter/material.dart';
import '../models/item_model.dart';
import '../services/firebase_item_api.dart';

class ItemProvider with ChangeNotifier {
  late FirebaseItemAPI itemService;
  late Stream<List<ItemModel>> _itemStream;
  Stream<List<ItemModel>>? _ownerStream;

  ItemProvider() {
    itemService = FirebaseItemAPI();
    _itemStream = itemService.getItems();
  }

  Stream<List<ItemModel>> get itemStream => _itemStream;
  Stream<List<ItemModel>>? get ownerStream => _ownerStream;
  Stream<List<ItemModel>>? get claimedStream => _claimedStream;
  Stream<List<ItemModel>>? get myReservedStream => _myReservedStream;

  Stream<List<ItemModel>>? _claimedStream;
  Stream<List<ItemModel>>? _myReservedStream;

  void fetchItems() {
    _itemStream = itemService.getItems();
    notifyListeners();
  }

  void fetchItemsByOwner(String ownerId) {
    _ownerStream = itemService.getItemsByOwner(ownerId);
    notifyListeners();
  }

  void fetchClaimedItems(String uid) {
    _claimedStream = itemService.getClaimedItems(uid);
    notifyListeners();
  }

  void fetchMyReservedItems(String uid) {
    _myReservedStream = itemService.getMyReservedItems(uid);
    notifyListeners();
  }

  Future<String?> addItem(ItemModel item) async {
    String? error = await itemService.addItem(item);
    notifyListeners();
    return error;
  }

  Future<String?> updateItem(String itemId, Map<String, dynamic> fields) async {
    String? error = await itemService.updateItem(itemId, fields);
    notifyListeners();
    return error;
  }

  Future<String?> claimItem(String itemId, String claimerId) async {
    String? error = await itemService.claimItem(itemId, claimerId);
    notifyListeners();
    return error;
  }

  Future<String?> deleteItem(String itemId) async {
    String? error = await itemService.deleteItem(itemId);
    notifyListeners();
    return error;
  }

  Future<String?> acceptClaim(String itemId, DateTime meetupTime) async {
    String? error = await itemService.acceptClaim(itemId, meetupTime);
    notifyListeners();
    return error;
  }

  Future<String?> rejectClaim(String itemId) async {
    String? error = await itemService.rejectClaim(itemId);
    notifyListeners();
    return error;
  }

  Future<String?> completeTransaction(String itemId) async {
    String? error = await itemService.completeTransaction(itemId);
    notifyListeners();
    return error;
  }
}
