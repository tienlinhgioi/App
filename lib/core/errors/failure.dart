import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String message;
  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

class ConnectionFailure extends Failure {
  const ConnectionFailure([super.message = 'Không thể kết nối mạng. Vui lòng thử lại.']);
}

class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Máy chủ đang gặp sự cố.']);
}

class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Không tìm thấy dữ liệu đã lưu.']);
}

class CancelledFailure extends Failure {
  const CancelledFailure([super.message = 'Yêu cầu đã bị hủy.']);
}
