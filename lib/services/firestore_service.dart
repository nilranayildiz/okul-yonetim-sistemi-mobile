import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  FirestoreService._();

  static final FirestoreService instance = FirestoreService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<QuerySnapshot<Map<String, dynamic>>> collectionStream(
    String collection, {
    String orderBy = 'created_at',
    bool descending = true,
  }) {
    return _db.collection(collection).orderBy(orderBy, descending: descending).snapshots();
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getAll(
    String collection, {
    String? orderBy,
    bool descending = true,
  }) async {
    Query<Map<String, dynamic>> query = _db.collection(collection);

    if (orderBy != null && orderBy.isNotEmpty) {
      query = query.orderBy(orderBy, descending: descending);
    }

    final snap = await query.get();
    return snap.docs;
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> getDoc(
    String collection,
    String id,
  ) {
    return _db.collection(collection).doc(id).get();
  }

  Future<String> addDoc(
    String collection,
    Map<String, dynamic> data,
  ) async {
    final payload = <String, dynamic>{
      ...data,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };

    final doc = await _db.collection(collection).add(payload);
    return doc.id;
  }

  Future<void> updateDoc(
    String collection,
    String id,
    Map<String, dynamic> data,
  ) {
    final payload = <String, dynamic>{
      ...data,
      'updated_at': DateTime.now().toIso8601String(),
    };

    return _db.collection(collection).doc(id).update(payload);
  }

  Future<void> deleteDoc(String collection, String id) {
    return _db.collection(collection).doc(id).delete();
  }

  Future<int> count(String collection) async {
    final snap = await _db.collection(collection).count().get();
    return snap.count ?? 0;
  }
}