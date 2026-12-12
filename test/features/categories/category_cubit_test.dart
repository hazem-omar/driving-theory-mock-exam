import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_application_1/core/errors/app_exception.dart';
import 'package:flutter_application_1/core/models/category_model.dart';
import 'package:flutter_application_1/core/repositories/category_repository.dart';
import 'package:flutter_application_1/core/state/request_status.dart';
import 'package:flutter_application_1/features/categories/cubit/category_cubit.dart';
import 'package:flutter_application_1/features/categories/cubit/category_state.dart';
import 'package:flutter_application_1/features/categories/services/category_image_service.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeCategoryRepository implements CategoryRepository {
  final List<StreamController<List<CategoryModel>>> controllers = [];
  final List<CategoryModel> created = [];
  final List<String> deletedIds = [];
  Object? createError;
  Object? deleteError;
  Completer<void>? createGate;

  StreamController<List<CategoryModel>> get lastController => controllers.last;

  @override
  Stream<List<CategoryModel>> getCategories() {
    final controller = StreamController<List<CategoryModel>>();
    controllers.add(controller);
    return controller.stream;
  }

  @override
  Future<CategoryModel?> getCategoryById(String id) async => null;

  @override
  Future<void> createCategory(CategoryModel category) async {
    created.add(category);
    await createGate?.future;
    if (createError != null) throw createError!;
  }

  @override
  Future<void> updateCategory(CategoryModel category) async {}

  @override
  Future<void> deleteCategory(String id) async {
    deletedIds.add(id);
    if (deleteError != null) throw deleteError!;
  }
}

class FakeCategoryImageService implements CategoryImageService {
  CategoryImage? pickResult;
  Object? pickError;
  Object? uploadError;
  Object? deleteError;
  String uploadUrl = 'https://storage.example/category.jpg';
  final List<CategoryImage> uploaded = [];
  final List<String> deletedUrls = [];

  @override
  Future<CategoryImage?> pickImage(CategoryImageSource source) async {
    if (pickError != null) throw pickError!;
    return pickResult;
  }

  @override
  Future<String> uploadImage(CategoryImage image) async {
    if (uploadError != null) throw uploadError!;
    uploaded.add(image);
    return uploadUrl;
  }

  @override
  Future<void> deleteImage(String imageUrl) async {
    deletedUrls.add(imageUrl);
    if (deleteError != null) throw deleteError!;
  }
}

// Runs [action] and returns every state the cubit emitted meanwhile
Future<List<CategoryState>> record(
  CategoryCubit cubit,
  Future<void> Function() action,
) async {
  final states = <CategoryState>[];
  final subscription = cubit.stream.listen(states.add);
  await action();
  await Future<void>.delayed(Duration.zero);
  await subscription.cancel();
  return states;
}

void main() {
  final image = CategoryImage(
    bytes: Uint8List.fromList([1, 2, 3]),
    contentType: 'image/png',
  );
  const car = CategoryModel(
    id: 'c1',
    name: 'Car',
    imageUrl: 'https://storage.example/car.jpg',
  );
  const bike = CategoryModel(
    id: 'c2',
    name: 'Bike',
    imageUrl: 'https://storage.example/bike.jpg',
  );

  late FakeCategoryRepository repository;
  late FakeCategoryImageService imageService;
  late CategoryCubit cubit;

  setUp(() {
    repository = FakeCategoryRepository();
    imageService = FakeCategoryImageService();
    cubit = CategoryCubit(
      categoryRepository: repository,
      imageService: imageService,
    );
  });

  group('loading categories', () {
    test('emits loading then the categories', () async {
      final states = await record(cubit, () async {
        await cubit.loadCategories();
        repository.lastController.add([car, bike]);
      });

      expect(states.map((s) => s.status).toList(), [
        RequestStatus.loading,
        RequestStatus.success,
      ]);
      expect(states.last.categories.length, 2);
      expect(states.last.categories.first, car);
    });

    test('emits an empty success state when there are no categories', () async {
      final states = await record(cubit, () async {
        await cubit.loadCategories();
        repository.lastController.add([]);
      });

      expect(states.last.status, RequestStatus.success);
      expect(states.last.categories.isEmpty, isTrue);
    });

    test('emits the AppException message when the stream fails', () async {
      final states = await record(cubit, () async {
        await cubit.loadCategories();
        repository.lastController.addError(
          const AppException(message: 'You do not have permission.'),
        );
      });

      expect(states.last.status, RequestStatus.error);
      expect(states.last.errorMessage, 'You do not have permission.');
    });

    test('emits a generic message for unexpected stream errors', () async {
      final states = await record(cubit, () async {
        await cubit.loadCategories();
        repository.lastController.addError(StateError('boom'));
      });

      expect(
        states.last.errorMessage,
        'Something went wrong. Please try again.',
      );
    });

    test('can be retried after an error', () async {
      final states = await record(cubit, () async {
        await cubit.loadCategories();
        repository.lastController.addError(const AppException(message: 'x'));
        await Future<void>.delayed(Duration.zero);
        await cubit.loadCategories();
        repository.lastController.add([car]);
      });

      expect(states.map((s) => s.status).toList(), [
        RequestStatus.loading,
        RequestStatus.error,
        RequestStatus.loading,
        RequestStatus.success,
      ]);
      expect(repository.controllers.length, 2);
    });

    test('stops listening when closed', () async {
      await cubit.loadCategories();
      expect(repository.lastController.hasListener, isTrue);

      await cubit.close();

      expect(repository.lastController.hasListener, isFalse);
    });
  });

  group('picking an image', () {
    test('stores the picked image', () async {
      imageService.pickResult = image;

      await cubit.pickImage(CategoryImageSource.gallery);

      expect(cubit.state.selectedImage, image);
    });

    test('keeps the current image when the user cancels', () async {
      imageService.pickResult = image;
      await cubit.pickImage(CategoryImageSource.gallery);

      imageService.pickResult = null;
      await cubit.pickImage(CategoryImageSource.camera);

      expect(cubit.state.selectedImage, image);
      expect(cubit.state.createStatus, RequestStatus.initial);
    });

    test('reports a picker failure', () async {
      imageService.pickError = const AppException(
        message: 'Could not open the camera.',
      );

      await cubit.pickImage(CategoryImageSource.camera);

      expect(cubit.state.createStatus, RequestStatus.error);
      expect(cubit.state.createError, 'Could not open the camera.');
      expect(cubit.state.selectedImage, isNull);
    });

    test('resetCreateForm clears the image and the status', () async {
      imageService.pickResult = image;
      await cubit.pickImage(CategoryImageSource.gallery);

      cubit.resetCreateForm();

      expect(cubit.state.selectedImage, isNull);
      expect(cubit.state.createStatus, RequestStatus.initial);
    });
  });

  group('creating a category', () {
    test('requires a name', () async {
      imageService.pickResult = image;
      await cubit.pickImage(CategoryImageSource.gallery);

      await cubit.createCategory(name: '   ');

      expect(cubit.state.createStatus, RequestStatus.error);
      expect(cubit.state.createError, 'Category name is required.');
      expect(imageService.uploaded.isEmpty, isTrue);
    });

    test('requires an image', () async {
      await cubit.createCategory(name: 'Car');

      expect(cubit.state.createStatus, RequestStatus.error);
      expect(
        cubit.state.createError,
        'Please select an image for the category.',
      );
      expect(repository.created.isEmpty, isTrue);
    });

    test(
      'uploads the image, then saves the category with an empty id',
      () async {
        imageService.pickResult = image;
        await cubit.pickImage(CategoryImageSource.gallery);

        final states = await record(
          cubit,
          () => cubit.createCategory(name: '  Car '),
        );

        expect(states.map((s) => s.createStatus).toList(), [
          RequestStatus.loading,
          RequestStatus.success,
        ]);
        expect(imageService.uploaded.length, 1);
        expect(repository.created.length, 1);
        expect(repository.created.first.id, '');
        expect(repository.created.first.name, 'Car');
        expect(repository.created.first.imageUrl, imageService.uploadUrl);
        expect(cubit.state.selectedImage, isNull);
      },
    );

    test('does not save the category when the upload fails', () async {
      imageService.pickResult = image;
      await cubit.pickImage(CategoryImageSource.gallery);
      imageService.uploadError = const AppException(
        message: 'Could not upload the image.',
      );

      await cubit.createCategory(name: 'Car');

      expect(cubit.state.createStatus, RequestStatus.error);
      expect(cubit.state.createError, 'Could not upload the image.');
      expect(repository.created.isEmpty, isTrue);
      expect(imageService.deletedUrls.isEmpty, isTrue);
      // The picked image is kept so the examiner can retry
      expect(cubit.state.selectedImage, image);
    });

    test('removes the uploaded image when saving the category fails', () async {
      imageService.pickResult = image;
      await cubit.pickImage(CategoryImageSource.gallery);
      repository.createError = const AppException(
        message: 'You do not have permission.',
      );

      await cubit.createCategory(name: 'Car');

      expect(cubit.state.createStatus, RequestStatus.error);
      expect(cubit.state.createError, 'You do not have permission.');
      expect(imageService.deletedUrls, [imageService.uploadUrl]);
      expect(cubit.state.selectedImage, image);
    });

    test('ignores a second submission while one is running', () async {
      imageService.pickResult = image;
      await cubit.pickImage(CategoryImageSource.gallery);
      repository.createGate = Completer<void>();

      final first = cubit.createCategory(name: 'Car');
      await Future<void>.delayed(Duration.zero);
      final second = cubit.createCategory(name: 'Car');
      repository.createGate!.complete();
      await Future.wait([first, second]);

      expect(repository.created.length, 1);
    });
  });

  group('deleting a category', () {
    test('deletes the category then its image', () async {
      final states = await record(cubit, () => cubit.deleteCategory(car));

      expect(states.map((s) => s.deleteStatus).toList(), [
        RequestStatus.loading,
        RequestStatus.success,
      ]);
      expect(repository.deletedIds, ['c1']);
      expect(imageService.deletedUrls, [car.imageUrl]);
    });

    test('still succeeds when the image cleanup fails', () async {
      imageService.deleteError = const AppException(message: 'nope');

      await cubit.deleteCategory(car);

      expect(cubit.state.deleteStatus, RequestStatus.success);
    });

    test('reports a failure and keeps the image', () async {
      repository.deleteError = const AppException(
        message: 'You do not have permission.',
      );

      await cubit.deleteCategory(car);

      expect(cubit.state.deleteStatus, RequestStatus.error);
      expect(cubit.state.deleteError, 'You do not have permission.');
      expect(imageService.deletedUrls.isEmpty, isTrue);
    });
  });
}
