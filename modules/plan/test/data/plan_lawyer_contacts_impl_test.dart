import 'package:common_base/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plan/data/service/plan_lawyer_contacts_impl.dart';
import 'package:plan/domain/services/plan_lawyer_contacts.dart';

class _MockLauncher extends Mock implements AppUrlLauncher {}

void main() {
  late _MockLauncher launcher;
  late PlanLawyerContactsImpl contacts;

  setUp(() {
    launcher = _MockLauncher();
    contacts = PlanLawyerContactsImpl(launcher: launcher);
  });

  group('PlanLawyerContactsImpl (К-7)', () {
    test('контакты клиента строкой', () {
      expect(contacts.contactOf(PlanLawyerChannel.telegram), '@pravogolik');
      expect(contacts.contactOf(PlanLawyerChannel.max), '+7 913 733 23 63');
    });

    test('Telegram — чат @pravogolik', () async {
      when(() => launcher.telegram(any())).thenAnswer((_) async => true);

      expect(await contacts.open(PlanLawyerChannel.telegram), isTrue);
      verify(() => launcher.telegram('@pravogolik')).called(1);
    });

    test('Max — чат по номеру; не открылось — false', () async {
      when(() => launcher.open(any())).thenAnswer((_) async => false);

      expect(await contacts.open(PlanLawyerChannel.max), isFalse);
      verify(() => launcher.open('https://max.ru/+79137332363')).called(1);
    });
  });
}
