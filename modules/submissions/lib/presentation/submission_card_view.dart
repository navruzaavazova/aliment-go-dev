import 'package:equatable/equatable.dart';

/// Что показать в `SubmissionCard` — готовые строки и флаги, без виджетов:
/// маппер тестируется без отрисовки.
class SubmissionCardView extends Equatable {
  const SubmissionCardView({
    required this.title,
    required this.subtitle,
    this.status,
    this.progress,
    this.metaStart,
    this.metaEnd,
    this.isMetaStartStrong = false,
    this.isMetaEndError = false,
    this.note,
    this.exitText,
    this.exitAction = SubmissionExitAction.none,
    this.link = SubmissionCardLink.none,
    this.hasErrorBorder = false,
  });

  final String title;
  final String subtitle;
  final SubmissionStatusView? status;
  final double? progress;
  final String? metaStart;
  final String? metaEnd;
  final bool isMetaStartStrong;
  final bool isMetaEndError;
  final String? note;
  final String? exitText;
  final SubmissionExitAction exitAction;
  final SubmissionCardLink link;
  final bool hasErrorBorder;

  /// Та же карточка с заполненными слотами — по состоянию подачи.
  SubmissionCardView copyWith({
    SubmissionStatusView? status,
    double? progress,
    String? metaStart,
    String? metaEnd,
    bool? isMetaStartStrong,
    bool? isMetaEndError,
    String? note,
    String? exitText,
    SubmissionExitAction? exitAction,
    SubmissionCardLink? link,
    bool? hasErrorBorder,
  }) => SubmissionCardView(
    title: title,
    subtitle: subtitle,
    status: status ?? this.status,
    progress: progress ?? this.progress,
    metaStart: metaStart ?? this.metaStart,
    metaEnd: metaEnd ?? this.metaEnd,
    isMetaStartStrong: isMetaStartStrong ?? this.isMetaStartStrong,
    isMetaEndError: isMetaEndError ?? this.isMetaEndError,
    note: note ?? this.note,
    exitText: exitText ?? this.exitText,
    exitAction: exitAction ?? this.exitAction,
    link: link ?? this.link,
    hasErrorBorder: hasErrorBorder ?? this.hasErrorBorder,
  );

  @override
  List<Object?> get props => [
    title,
    subtitle,
    status,
    progress,
    metaStart,
    metaEnd,
    isMetaStartStrong,
    isMetaEndError,
    note,
    exitText,
    exitAction,
    link,
    hasErrorBorder,
  ];
}

/// Статус справа в шапке: подпись и вид.
class SubmissionStatusView extends Equatable {
  const SubmissionStatusView(this.label, this.kind);

  final String label;
  final SubmissionStatusKind kind;

  @override
  List<Object?> get props => [label, kind];
}

/// Вид статуса: жёлтый бейдж срока второй стороны или пилюля тона.
enum SubmissionStatusKind { wait, error, neutral, success }

/// Как открыть документ-выход: «Открыть» в строке-выходе или кнопкой
/// «Открыть жалобу».
enum SubmissionExitAction { none, open, openComplaint }

/// Ссылка карточки.
enum SubmissionCardLink { none, responseArrived, addDelivery }
