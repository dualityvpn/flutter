import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/shared/domain/entities/web_view_params.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

/// What a VPN on the router does and where the guide is. The router is set up from a computer,
/// so the page opens the guide or sends its link elsewhere; it holds no setup of its own.
class RouterSetupPage extends StatelessWidget {
  /// The guide on the site: `RouterSetupGuide.url` in the app.
  final String guideUrl;

  const RouterSetupPage({
    super.key,
    required this.guideUrl,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;
    final TextStyle? descriptionStyle = styles?.titleMedium.copyWith(
      color: AppColors.textBlack,
      fontWeight: FontWeight.w400,
    );
    final TextStyle? noteStyle = styles?.bodyMedium.copyWith(
      color: AppColors.gray,
    );

    return Theme(
      data: AppThemes.blackAndWhite,
      child: Scaffold(
        backgroundColor: AppColors.white,
        appBar: CustomAppBar(
          title: Text(S.current.routerTitle),
          leadingColor: AppColors.textBlack,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(S.current.routerDescription, style: descriptionStyle),
                        const SizedBox(height: 16.0),
                        Text(S.current.routerSupported, style: noteStyle),
                        const SizedBox(height: 8.0),
                        Text(S.current.routerComputer, style: noteStyle),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16.0),
                ElevatedButton(
                  onPressed: () => context.pushNamed(
                    AppRoutes.webview.name,
                    extra: WebViewParams(
                      url: guideUrl,
                      title: S.current.routerTitle,
                    ),
                  ),
                  child: Text(S.current.routerOpenGuide),
                ),
                const SizedBox(height: 12.0),
                ElevatedButton(
                  style: whiteBorderedElevatedButton,
                  onPressed: () => SharePlus.instance.share(
                    ShareParams(uri: Uri.parse(guideUrl)),
                  ),
                  child: Text(S.current.routerSendLink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
