part of 'khatmah_cubit.dart';

class KhatmahState extends Equatable {
  final KhatmahPlan plan;
  final bool justCompletedDailyWird;
  final bool justCompletedFullKhatmah;

  const KhatmahState({
    required this.plan,
    this.justCompletedDailyWird = false,
    this.justCompletedFullKhatmah = false,
  });

  factory KhatmahState.initial() => KhatmahState(plan: KhatmahPlan.empty());

  KhatmahState copyWith({
    KhatmahPlan? plan,
    bool? justCompletedDailyWird,
    bool? justCompletedFullKhatmah,
  }) {
    return KhatmahState(
      plan: plan ?? this.plan,
      justCompletedDailyWird: justCompletedDailyWird ?? false,
      justCompletedFullKhatmah: justCompletedFullKhatmah ?? false,
    );
  }

  @override
  List<Object?> get props => [plan, justCompletedDailyWird, justCompletedFullKhatmah];
}
