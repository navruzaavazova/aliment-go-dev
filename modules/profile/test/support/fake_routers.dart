import 'package:flutter/widgets.dart';
import 'package:profile/profile.dart';

class FakeProfileRouter implements ProfileRouter {
  final List<String> calls = <String>[];

  @override
  void back(BuildContext context) => calls.add('back');

  @override
  void openPolicy(BuildContext context) => calls.add('policy');

  @override
  void openLogin(BuildContext context) => calls.add('login');

  @override
  void openRegister(BuildContext context) => calls.add('register');

  @override
  void toLoginAfterLogout(BuildContext context, {String? email}) =>
      calls.add('logout:$email');

  @override
  void openDeleteConfirm(BuildContext context, {required String email}) =>
      calls.add('delete:$email');
}

class FakeDeleteAccountRouter implements DeleteAccountRouter {
  final List<String> calls = <String>[];

  @override
  void close(BuildContext context) => calls.add('close');

  @override
  void openPasswordReset(BuildContext context, {required String email}) =>
      calls.add('reset:$email');

  @override
  void toGuestHomeAfterDelete(BuildContext context) => calls.add('deleted');
}
