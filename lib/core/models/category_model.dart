class CategoryModel {
  final String id;
  final String name;
  final String imageUrl;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.imageUrl,
  });

  // Convert Model to Map for Firestore
  Map<String, dynamic> toMap() {
    return {'name': name, 'imageUrl': imageUrl};
  }

  // Convert Firestore Map to Model
  factory CategoryModel.fromMap(String id, Map<String, dynamic> map) {
    return CategoryModel(
      id: id,
      name: map['name'] as String,
      imageUrl: map['imageUrl'] as String,
    );
  }
}
