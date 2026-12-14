import 'package:duality/features/routing/presentation/widgets/exclude_all_widget.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/servers/presentation/widgets/server_item.dart';
import 'package:flutter/material.dart';

class ServersListView extends StatefulWidget {
  final List<RemoteVpnServerEntity> servers;
  final RemoteVpnServerEntity? selectedServer;
  final Function(RemoteVpnServerEntity)? onChanged;
  final VoidCallback? excludeAll;
  final bool? isExcludeAll;

  const ServersListView({
    super.key,
    required this.servers,
    required this.selectedServer,
    required this.onChanged,
    this.excludeAll,
    this.isExcludeAll,
  });

  @override
  State<ServersListView> createState() => _ServersListViewState();
}

class _ServersListViewState extends State<ServersListView> {
  RemoteVpnServerEntity? selectedValue;
  bool isExcludeAll = false;

  @override
  void initState() {
    super.initState();
    selectedValue = widget.selectedServer;
    if (widget.isExcludeAll ?? false) {
      isExcludeAll = true;
      selectedValue = null;
    }
  }

  bool get withExclude => widget.excludeAll != null && widget.isExcludeAll != null;

  @override
  Widget build(BuildContext context) {
    final int itemCount = !withExclude ? widget.servers.length : widget.servers.length + 1;

    return ListView.separated(
      itemBuilder: (context, index) {
        if (index == 0 && withExclude) {
          return ExcludeAllWidget(
            onPressed: !isExcludeAll ? excludeAll : null,
            isSelected: isExcludeAll,
          );
        }
        final serverIndex = !withExclude ? index : index - 1;
        final RemoteVpnServerEntity server = widget.servers[serverIndex];

        return ServerItem(
          server: server,
          isSelected: server.id == selectedValue?.id,
          onPressed: () => selectServer(server),
        );
      },
      separatorBuilder: (context, index) => const Divider(
        height: 1.0,
        indent: 45.0,
        endIndent: 16.0,
      ),
      itemCount: itemCount,
    );
  }

  void selectServer(RemoteVpnServerEntity server) {
    if (selectedValue?.countryCode == server.id) {
      return;
    }
    selectedValue = server;
    isExcludeAll = false;
    setState(() {});
    widget.onChanged?.call(server);
  }

  void excludeAll() {
    isExcludeAll = !isExcludeAll;
    if (isExcludeAll) {
      selectedValue = null;
      widget.excludeAll?.call();
    }
    setState(() {});
  }
}
