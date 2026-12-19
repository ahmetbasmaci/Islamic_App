import 'package:dartz/dartz.dart';

import '../error/failure/failure.dart';

abstract class IUseCaseAsync<T, Params> {
  Future<Either<Failure, T>> call(Params params);
}
