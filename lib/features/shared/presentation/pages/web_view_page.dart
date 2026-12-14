import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/shared/domain/entities/web_view_params.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/page_body.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class WebViewPage extends StatefulWidget {
  const WebViewPage({
    super.key,
    required this.params,
  });

  final WebViewParams params;

  @override
  State<WebViewPage> createState() => _WebViewPageState();
}

class _WebViewPageState extends State<WebViewPage> {
  late final WebViewController controller;
  bool isLoading = false;

  @override
  void initState() {
    controller = WebViewController();
    final uri = Uri.tryParse(widget.params.url);
    if (uri == null) {
      return;
    }

    super.initState();
    prepareController(uri: uri);
  }

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Theme(
      data: AppThemes.blackAndWhite,
      child: DecoratedBox(
        decoration: const BoxDecoration(color: AppColors.white),
        child: Scaffold(
          extendBodyBehindAppBar: true,
          appBar: CustomAppBar(
            title: Text(
              widget.params.title ?? "",
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: styles?.titleMedium.copyWith(fontSize: 17.0, fontWeight: FontWeight.w600, color: Colors.black),
            ),
            leadingColor: AppColors.textBlack,
          ),
          body: PageBody(
            fit: StackFit.expand,
            isLoading: isLoading,
            child: Container(
              color: AppColors.white,
              child: WebViewWidget(controller: controller),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> prepareController({required Uri uri}) async {
    isLoading = true;
    setState(() {});
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await controller.loadRequest(uri);
    isLoading = false;
    setState(() {});
  }
}
