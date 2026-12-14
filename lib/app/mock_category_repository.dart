import '../core/models/category_model.dart';
import '../core/repositories/category_repository.dart';

class MockCategoryRepository implements CategoryRepository {
  final List<CategoryModel> _categories = [
    const CategoryModel(id: 'category1', name: 'Passenger Car', imageUrl: ''),
    const CategoryModel(
      id: 'category2',
      name: 'Private Motorbike',
      imageUrl: '',
    ),
    const CategoryModel(
      id: 'category3',
      name: 'Commercial Truck',
      imageUrl: '',
    ),
  ];

  @override
  Stream<List<CategoryModel>> getCategories() {
    return Stream.value(_categories);
  }

  @override
  Future<CategoryModel?> getCategoryById(String id) async {
    for (final category in _categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  @override
  Future<void> createCategory(CategoryModel category) async {
    throw UnimplementedError('Mock only');
  }

  @override
  Future<void> updateCategory(CategoryModel category) async {
    throw UnimplementedError('Mock only');
  }

  @override
  Future<void> deleteCategory(String id) async {
    throw UnimplementedError('Mock only');
  }
}
