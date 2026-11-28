import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:ournego/core/ournego_text_styles.dart';
import 'package:ournego/core/routing/route_names.dart';
import 'package:ournego/features/navigation/presentation/widgets/profile_menu/profile_menu_actions.dart';
import 'package:ournego/features/navigation/presentation/widgets/profile_menu/profile_menu_dialog_widget.dart';
import 'package:ournego/shared/widgets/container_transform/container_transform_origin.dart';

/// "Mi negocio" pill and the settings button (opens the account menu, or the
/// access screen without a session).
class BusinessPanelHeader extends ConsumerWidget {
  const BusinessPanelHeader({super.key, required this.isLogged});

  final bool isLogged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final border = Border.all(
      color: colorScheme.outline.withValues(alpha: 0.3),
    );
    final label = isLogged ? 'Ajustes' : 'Iniciar sesión';

    return SizedBox(
      height: 50,
      child: Row(
        children: [
          Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(24),
              border: border,
            ),
            child: Text(
              'Mi negocio',
              style: OurnegoTextStyles.sheetTitle.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
          ),
          const Spacer(),
          ContainerTransformTrigger(
            radius: 25,
            builder: (context, trigger) => Semantics(
              button: true,
              label: label,
              excludeSemantics: true,
              child: Material(
                color: colorScheme.surface,
                shape: CircleBorder(
                  side: BorderSide(
                    color: colorScheme.outline.withValues(alpha: 0.3),
                  ),
                ),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    if (isLogged) {
                      openProfileMenu(
                        context,
                        ref,
                        origin: ProfileMenuOrigin.businessPanel,
                        trigger: trigger,
                      );
                      return;
                    }
                    context.push(AuthRoutes.authSelection);
                  },
                  child: SizedBox(
                    width: 50,
                    height: 50,
                    child: Icon(
                      isLogged ? Icons.settings_rounded : Icons.login_rounded,
                      size: 24,
                      color: colorScheme.onSurface.withValues(alpha: 0.75),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
