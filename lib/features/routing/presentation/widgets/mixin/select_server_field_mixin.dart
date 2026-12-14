part of 'package:duality/features/routing/presentation/widgets/select_server_field.dart';

mixin SelectServerFieldMixin on State<SelectServerField> {
  final TextEditingController controller = TextEditingController();

  @override
  void initState() {
    final String? countryCode = widget.selectedValue?.countryCode;
    controller.text = (countryCode?.isEmpty ?? true)
        ? ''
        : PhoneCodes.getPhoneCountryDataByCountryCode(countryCode!)?.country ?? '';
    super.initState();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _showServerModalBottomSheet() async => await showModalBottomSheet<RemoteVpnServerEntity?>(
    context: context,
    builder: (context) => DecoratedBottomSheet(
      height: MediaQuery.sizeOf(context).height * 0.87,
      child: ServersListView(
        servers: widget.servers,
        selectedServer: widget.selectedValue,
        onChanged: (server) => widget.onChanged?.call(server),
        excludeAll: widget.excludeAll,
        isExcludeAll: widget.isExcludeAll,
      ),
    ),
    isScrollControlled: true,
  );
}
