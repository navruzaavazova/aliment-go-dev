import 'dart:typed_data';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:documents/domain/entities/document_outcome.dart';
import 'package:documents/domain/entities/document_passport.dart';
import 'package:documents/domain/entities/document_target.dart';
import 'package:reference/reference.dart';

/// Данные S9 для тестов: тексты — наши заглушки по кадрам макета, не
/// тексты клиента.
abstract final class DocumentFixture {
  static const caseId = '0aa00021-0000-4000-8000-000000000001';
  static const caseTitle = 'Иванов И. И.';
  static const documentId = 'doc-1';

  static const arrestTarget = DocumentTarget(
    caseId: caseId,
    templateId: 'pet_arrest_accounts_property',
    stepNumber: 2,
    stepTitle: 'базовые ходатайства',
  );

  /// Срок шага — 16 рабочих дней с вручения (AG-0022).
  static const deadline = Deadline(
    kind: DeadlineKind.workingDays,
    value: 16,
    from: DeadlineFrom.delivery,
    submissionTemplateId: 'pet_arrest_accounts_property',
  );

  /// План построен 01.10.2026.
  static final planCreatedAt = DateTime.utc(2026, 10, 1, 9);

  /// [arrestTarget] со сроком шага и днём плана — S9 с отметкой подачи.
  static final markTarget = DocumentTarget(
    caseId: caseId,
    templateId: 'pet_arrest_accounts_property',
    stepNumber: 2,
    stepTitle: 'базовые ходатайства',
    deadline: deadline,
    planCreatedAt: planCreatedAt,
  );

  /// Подача по плану: лично 06.10.2026 — ответ до 28.10.2026 (трек).
  static final submission = Submission(
    id: 'sub-1',
    templateId: 'pet_arrest_accounts_property',
    submittedAt: DateTime(2026, 10, 6),
    deliveredAt: DateTime(2026, 10, 6),
    channel: SubmissionChannel.inPerson,
  );

  static final submissionDue = DateTime(2026, 10, 28);

  /// Трек подачи [submissionId] с бэкенда: срок до [dueAt] (D63).
  static SubmissionTrack track(
    String? submissionId, {
    DateTime? dueAt,
    TrackDeadlineKind kind = TrackDeadlineKind.workingDays,
    SubmissionTrackState state = SubmissionTrackState.waiting,
  }) => SubmissionTrack(
    submissionId: submissionId ?? '',
    state: state,
    deadlineKind: kind,
    deadlineFrom: TrackDeadlineFrom.delivery,
    deadlineTotal: 16,
    elapsed: 0,
    dueAt: dueAt,
    exitInPlan: false,
  );

  static const piiTarget = DocumentTarget(
    caseId: caseId,
    templateId: 'req_open_enforcement',
    stepNumber: 1,
    stepTitle: 'возбуждение производства',
  );

  static const passport = DocumentPassport(
    title: 'Ходатайство об аресте счетов и имущества',
    purpose: 'Арестовать счета и имущество должника в счёт долга',
    addressee: DocumentAddressee(
      bailiffName: 'Смирнова А. В.',
      ospName: 'Тверской ОСП',
    ),
    howToSubmit: 'Лично под штамп или почтой с описью',
    responseTerm: '16 рабочих дней',
  );

  static const waitPassport = DocumentPassport(
    title: 'Ходатайство об ограничении выезда должника',
    purpose: 'Запретить должнику выезд из России до погашения долга',
    addressee: DocumentAddressee(
      bailiffName: 'Смирнова А. В.',
      ospName: 'Тверской ОСП',
    ),
    howToSubmit: 'Лично под штамп или почтой с описью',
    whenToSubmit: 'Вместе с базовым комплексом, шаг 2',
  );

  static const property = MissingField(
    field: 'debtor_profile.known_property',
    label: 'Известное имущество должника',
    hint: 'Автомобиль, квартира, доля',
    isRequired: true,
    kind: MissingFieldKind.text,
    isTransient: false,
  );

  static const employer = MissingField(
    field: 'debtor_profile.employer_name',
    label: 'Место работы должника',
    hint: 'ООО «Ромашка», Москва',
    isRequired: false,
    kind: MissingFieldKind.text,
    affectsParagraph: 'об аресте зарплаты',
    isTransient: false,
  );

  static const arrestFields = [property, employer];

  static const passportNumber = MissingField(
    field: 'creditor.passport',
    label: 'Серия и номер',
    hint: '45 12 345678',
    isRequired: true,
    kind: MissingFieldKind.text,
    group: 'Паспорт взыскателя',
    isTransient: true,
  );

  static const passportIssuedAt = MissingField(
    field: 'creditor.passport_issued_at',
    label: 'Дата выдачи',
    isRequired: true,
    kind: MissingFieldKind.date,
    group: 'Паспорт взыскателя',
    isTransient: true,
  );

  static const snils = MissingField(
    field: 'creditor.snils',
    label: 'СНИЛС',
    hint: '123-456-789 01',
    isRequired: true,
    kind: MissingFieldKind.text,
    group: 'Паспорт взыскателя',
    isTransient: true,
  );

  static const bankAccount = MissingField(
    field: 'creditor.bank.account',
    label: 'Счёт и банк',
    hint: '40817… · БИК 044525225',
    isRequired: true,
    kind: MissingFieldKind.text,
    group: 'Куда перечислять алименты',
    isTransient: true,
  );

  static const piiFields = [
    passportNumber,
    passportIssuedAt,
    snils,
    bankAccount,
  ];

  /// Жалоба 2-го уровня (AG-0026, D65): адресат ГУФССП.
  static const complaintTarget = DocumentTarget(
    caseId: caseId,
    templateId: 'complaint_ufssp_head',
    stepNumber: 3,
    stepTitle: 'жалоба 2-го уровня',
  );

  static const complaintPassport = DocumentPassport(
    title: 'Жалоба руководителю ГУФССП на начальника ОСП',
    addressee: DocumentAddressee(ospName: 'Тверской ОСП'),
    howToSubmit: 'Лично под штамп или почтой с описью',
    responseTerm: '10 рабочих дней',
  );

  static const ufsspAddress = MissingField(
    field: 'enforcement.ufssp.address',
    label: 'Адрес ГУФССП',
    hint: 'Город, улица, дом',
    isRequired: true,
    kind: MissingFieldKind.text,
    group: 'ГУФССП вашего региона',
    isTransient: false,
    notice: MissingFieldNotice.ufsspInstruction,
  );

  static const ufsspHead = MissingField(
    field: 'enforcement.ufssp_head_name',
    label: 'ФИО руководителя ГУФССП',
    isRequired: true,
    kind: MissingFieldKind.text,
    group: 'ГУФССП вашего региона',
    isTransient: false,
  );

  /// Регион не выбран: название ГУФССП бэкенд не подставил и просит полем.
  static const ufsspName = MissingField(
    field: 'enforcement.ufssp.name',
    label: 'Название ГУФССП',
    hint: 'ГУФССП по Новосибирской области',
    isRequired: true,
    kind: MissingFieldKind.text,
    group: 'ГУФССП вашего региона',
    isTransient: false,
    notice: MissingFieldNotice.ufsspInstruction,
  );

  static const newCircumstances = MissingField(
    field: 'complaint.new_circumstances',
    label: 'Новые обстоятельства о должнике',
    hint: 'Например: сменил работу, получает наличными',
    isRequired: false,
    kind: MissingFieldKind.multiline,
    group: 'Если есть что добавить',
    isTransient: true,
    maxLength: 1000,
    notice: MissingFieldNotice.documentOnly,
  );

  static const newProperty = MissingField(
    field: 'complaint.new_property',
    label: 'Новые сведения об имуществе',
    hint: 'Например: купил машину, продал квартиру',
    isRequired: false,
    kind: MissingFieldKind.multiline,
    group: 'Если есть что добавить',
    isTransient: true,
    maxLength: 1000,
    notice: MissingFieldNotice.documentOnly,
  );

  static const complaintFields = [
    ufsspAddress,
    ufsspHead,
    newCircumstances,
    newProperty,
  ];

  /// Сайт ГУФССП Новосибирской области — регион `54` в анкете.
  static final regionSite = Uri.https('r54.fssp.gov.ru');

  static final link = FileLink(
    url: 'https://files.test/a.docx?sig=1',
    expiresAt: DateTime.utc(2026, 10, 7, 12),
    fileName: 'Арест счетов и имущества.docx',
  );

  static final file = DocumentFile(documentId: documentId, link: link);

  static final bytes = Uint8List.fromList([80, 75, 3, 4]);

  /// Документ каталога открытого документа — как [catalogItem] по умолчанию.
  static const item = CatalogItem(
    id: 'pet_arrest_accounts_property',
    title: 'Ходатайство об аресте счетов и имущества',
    hasTemplate: true,
    purpose: 'Арестовать счета и имущество должника в счёт долга',
    howToSubmit: 'Лично под штамп или почтой с описью',
    responseTerm: '16 рабочих дней',
    whenToSubmit: '  ',
  );

  static CatalogItem catalogItem({
    String id = 'pet_arrest_accounts_property',
    bool hasTemplate = true,
  }) => CatalogItem(
    id: id,
    title: passport.title,
    hasTemplate: hasTemplate,
    purpose: passport.purpose,
    howToSubmit: passport.howToSubmit,
    responseTerm: passport.responseTerm,
    whenToSubmit: '  ',
  );

  static Catalog catalog({bool hasTemplate = true}) => Catalog(
    version: 'v4',
    items: [catalogItem(hasTemplate: hasTemplate)],
  );

  static Case caseEntity({
    Enforcement? enforcement,
    List<Submission> submissions = const [],
    List<SubmissionTrack> tracks = const [],
    CaseStatus status = CaseStatus.active,
  }) => Case(
    id: caseId,
    title: 'Иванов И. И.',
    status: status,
    planStatus: PlanStatus.actual,
    createdAt: DateTime.utc(2026, 9),
    updatedAt: DateTime.utc(2026, 10),
    facts: Facts(
      enforcement:
          enforcement ??
          const Enforcement(
            osp: Osp(name: 'Тверской ОСП', address: 'Москва'),
            bailiffName: 'Смирнова А. В.',
          ),
      submissions: submissions,
    ),
    submissionTracks: tracks,
  );
}
