part of 'mushaf_qiraat_cubit.dart';

class MushafQiraatState extends Equatable {
  final QiraahRiwayah activeRiwayah;
  final bool showDiffsWithCounterpart;
  final Map<int, MushafPageLayout> loadedPages;
  final String? errorMessage;

  const MushafQiraatState({
    required this.activeRiwayah,
    required this.showDiffsWithCounterpart,
    required this.loadedPages,
    this.errorMessage,
  });

  factory MushafQiraatState.initial() => const MushafQiraatState(
        activeRiwayah: QiraahRiwayah.hafsAsim,
        showDiffsWithCounterpart: true,
        loadedPages: {},
      );

  RiwayahProfile get activeProfile => RiwayahCatalog.byType(activeRiwayah);
  RiwayahProfile get counterpartProfile => RiwayahCatalog.byType(activeProfile.counterpart);

  MushafQiraatState copyWith({
    QiraahRiwayah? activeRiwayah,
    bool? showDiffsWithCounterpart,
    Map<int, MushafPageLayout>? loadedPages,
    String? errorMessage,
  }) {
    return MushafQiraatState(
      activeRiwayah: activeRiwayah ?? this.activeRiwayah,
      showDiffsWithCounterpart: showDiffsWithCounterpart ?? this.showDiffsWithCounterpart,
      loadedPages: loadedPages ?? this.loadedPages,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        activeRiwayah,
        showDiffsWithCounterpart,
        loadedPages,
        errorMessage,
      ];
}
