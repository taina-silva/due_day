import 'package:equatable/equatable.dart';

class RemindersState extends Equatable {
  /// OS notifications (bills and cards) scheduled by the last refresh.
  final int scheduledCount;

  const RemindersState({this.scheduledCount = 0});

  @override
  List<Object?> get props => [scheduledCount];
}
