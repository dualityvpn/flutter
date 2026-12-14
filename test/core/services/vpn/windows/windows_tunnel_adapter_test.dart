import 'package:duality/core/services/vpn/windows/windows_commands.dart';
import 'package:duality/core/services/vpn/windows/windows_tunnel_adapter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final commands = WindowsTunnelAdapter.configure();
  final lines = commands.map((command) => command.toString()).toList();

  test('every command is netsh on the tunnel adapter, never on another interface', () {
    for (final command in commands) {
      expect(command.executable, 'netsh');
      expect(command.arguments.any((argument) => argument.endsWith('=${WindowsTunnelAdapter.name}')), isTrue,
          reason: '$command');
    }
  });

  test('addresses and routes are in the active store only: nothing survives the adapter or a reboot', () {
    for (final line in lines.where((line) => line.contains(' address ') || line.contains(' route '))) {
      if (line.contains('dnsservers')) continue;
      expect(line, contains('store=active'), reason: line);
    }
  });

  test('the default route of the computer is left alone: the tunnel adds the two halves', () {
    expect(lines.where((line) => line.contains(' route ')).map((line) => RegExp(r'prefix=(\S+)').firstMatch(line)!.group(1)),
        ['0.0.0.0/1', '128.0.0.0/1', '::/1', '8000::/1']);
    expect(lines.any((line) => line.contains('0.0.0.0/0') || line.contains('::/0') || line.contains('delete')), isFalse);
  });

  test('DNS servers in order, the first one replacing what Windows set', () {
    expect(lines.where((line) => line.contains('dnsservers')).toList(), [
      'netsh interface ipv4 set dnsservers name=DualityTunnel source=static address=8.8.8.8 register=none validate=no',
      'netsh interface ipv4 add dnsservers name=DualityTunnel address=1.1.1.1 index=2 validate=no',
    ]);
  });

  test('duplicate address detection is off before the address is set, so the address is usable at once', () {
    final dad = lines.indexWhere((line) => line.contains('ipv4 set interface') && line.contains('dadtransmits=0'));
    expect(dad, isNonNegative);
    expect(dad, lessThan(lines.indexWhere((line) => line.contains('set address'))));
    expect(lines.any((line) => line.contains('ipv6 set interface') && line.contains('dadtransmits=0')), isTrue);
  });

  test('the address is set before the routes that use the adapter', () {
    final address = lines.indexWhere((line) => line.contains('set address'));
    final firstRoute = lines.indexWhere((line) => line.contains(' route '));
    expect(address, lessThan(firstRoute));
  });

  test('clear takes away exactly the routes and the IPv6 address configure adds, on the adapter only', () {
    final cleared = WindowsTunnelAdapter.clear().map((command) => command.toString()).toList();
    for (final line in cleared) {
      expect(line, contains('interface=DualityTunnel'));
      expect(line, contains(' delete '));
    }
    String prefixOf(String line) => RegExp(r'prefix=(\S+)').firstMatch(line)!.group(1)!;
    expect(cleared.where((line) => line.contains(' route ')).map(prefixOf),
        lines.where((line) => line.contains(' route ')).map(prefixOf));
    expect(cleared.last, contains('address=fdfe:dcba:9876::2 '));
  });

  test('a leftover xray.exe is stopped by its path only', () {
    final command = WindowsTunnelAdapter.stopLeftoverXray(r"C:\Program Files\Duality's\xray.exe");
    expect(command.executable, 'powershell');
    expect(command.arguments.last, contains(r"$_.Path -eq 'C:\Program Files\Duality''s\xray.exe'"));
  });

  test('all address, DNS and route commands run in one netsh process', () {
    final script = WindowsTunnelAdapter.script(commands);
    expect(script.split('\r\n'), [for (final command in commands) command.arguments.join(' ')]);
    expect(WindowsTunnelAdapter.netshScript(r'C:\data\s.txt').toString(), r'netsh -f C:\data\s.txt');
  });

  test('leftover device entries are listed and removed with pnputil, no PowerShell', () {
    expect(WindowsTunnelAdapter.listDisconnectedNetDevices.toString(), 'pnputil /enum-devices /disconnected /class Net');
    expect(WindowsTunnelAdapter.removeDevice(r'SWD\WINTUN\{1}').toString(), r'pnputil /remove-device SWD\WINTUN\{1}');
  });

  test('commands compare by value', () {
    expect(const ProcessCommand('route', ['print']), const ProcessCommand('route', ['print']));
    expect(const ProcessCommand('route', ['print']), isNot(const ProcessCommand('route', ['add'])));
  });
}
