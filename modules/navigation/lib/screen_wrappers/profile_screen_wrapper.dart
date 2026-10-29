import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/profile_router_impl.dart';
import 'package:profile/profile.dart';

/// Враппер профиля S11 и S11-guest — без гварда: профиль открыт гостю (D71).
@RoutePage()
class ProfileScreenWrapper extends StatelessWidget {
  const ProfileScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) =>
      const ProfileScreen(router: ProfileRouterImpl());
}
