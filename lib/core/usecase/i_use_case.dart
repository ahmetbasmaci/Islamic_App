import 'package:dartz/dartz.dart';

import '../error/failure/failure.dart';

abstract class IUseCase<T, Params> {
  Either<Failure, T> call(Params params);
}
