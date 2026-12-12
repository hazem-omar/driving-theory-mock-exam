import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' show FirebaseException;

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/models/category_model.dart';
import '../../../core/repositories/category_repository.dart';

class FirebaseCategoryRepository implements CategoryRepository {
  FirebaseCategoryRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _categories =>
      _firestore.collection(AppConstants.categoriesCollection);

  @override
  Stream<List<CategoryModel>> getCategories() {
    return _categories
        .snapshots()
        .map(_toSortedCategories)
        .transform(
          StreamTransformer<
            List<CategoryModel>,
            List<CategoryModel>
          >.fromHandlers(
            handleError: (error, stackTrace, sink) {
              sink.addError(_mapError(error), stackTrace);
            },
          ),
        );
  }

  @override
  Future<CategoryModel?> getCategoryById(String id) {
    return _guard(() async {
      final document = await _categories.doc(id).get();
      final data = document.data();

      if (!document.exists || data == null) return null;

      return CategoryModel.fromMap(document.id, data);
    });
  }

  @override
  Future<void> createCategory(CategoryModel category) {
    return _guard(() => _categories.doc().set(category.toMap()));
  }

  @override
  Future<void> updateCategory(CategoryModel category) {
    return _guard(() => _categories.doc(category.id).update(category.toMap()));
  }

  @override
  Future<void> deleteCategory(String id) {
    return _guard(() => _categories.doc(id).delete());
  }

  List<CategoryModel> _toSortedCategories(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final categories = <CategoryModel>[];

    for (final document in snapshot.docs) {
      try {
        categories.add(CategoryModel.fromMap(document.id, document.data()));
      } on TypeError {
        continue;
      }
    }

    categories.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );

    return categories;
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException catch (e) {
      throw _mapError(e);
    } on TypeError {
      throw const AppException(message: 'The category data is invalid.');
    }
  }

  AppException _mapError(Object error) {
    if (error is AppException) return error;

    if (error is FirebaseException) {
      final message = switch (error.code) {
        'permission-denied' =>
          'You do not have permission to perform this action.',
        'unavailable' =>
          'Service unavailable. Check your connection and try again.',
        'not-found' => 'Category not found.',
        _ => 'Could not complete the request. Please try again.',
      };

      return AppException(message: message, code: error.code);
    }

    return const AppException(
      message: 'Could not complete the request. Please try again.',
    );
  }
}
