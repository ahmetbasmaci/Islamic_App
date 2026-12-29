import 'package:firebase_storage/firebase_storage.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import '../../error/exceptions/app_exceptions.dart';
import 'firebase_bootstrap.dart';

abstract class IFirebaseStorageConsumer {
  Future<String> getUrl(FireBaseStorageFileName fileName, int id);
}

class FirebaseStorageConsumer implements IFirebaseStorageConsumer {
  @override

  /// Retrieves the URL of a file from Firebase Storage.
  ///
  /// Awaits [FirebaseBootstrap.ensureInitialized] so downloads never race ahead
  /// of deferred Firebase/App Check activation.
  Future<String> getUrl(FireBaseStorageFileName fileName, int id) async {
    await FirebaseBootstrap.ensureInitialized();
    ListResult filesList =
        await FirebaseStorage.instance.ref(fileName.name).listAll();

    for (var element in filesList.items) {
      if (element.name.contains(id.toString())) {
        String url = await element.getDownloadURL();
        return url;
      }
    }
    throw ServerException(
        'Firebase file name id not found file name: $fileName id: $id');
  }
}
