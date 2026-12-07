import '../models/category_model.dart';

abstract class CategoryRepository {
  // Get all categories
  Stream<List<CategoryModel>> getCategories();

  // Get one category by ID
  Future<CategoryModel?> getCategoryById(String id);

  // Create a new category
  Future<void> createCategory(CategoryModel category);

  // Update an existing category
  Future<void> updateCategory(CategoryModel category);

  // Delete a category
  Future<void> deleteCategory(String id);
}
