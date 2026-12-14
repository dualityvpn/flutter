import 'package:duality/core/services/vpn/windows/windows_network_parsers.dart';
import 'package:flutter_test/flutter_test.dart';

const _routePrint = '''
===========================================================================
Interface List
  6...1e aa f8 ce ea d4 ......Red Hat VirtIO Ethernet Adapter
 47...........................Xray Tunnel
  1...........................Software Loopback Interface 1
===========================================================================

IPv4 Route Table
===========================================================================
Active Routes:
Network Destination        Netmask          Gateway       Interface  Metric
          0.0.0.0          0.0.0.0     192.0.2.1     192.0.2.4     25
          0.0.0.0          0.0.0.0      192.168.1.1     192.168.1.20     35
          0.0.0.0        128.0.0.0         On-link      10.233.233.2      1
===========================================================================
Persistent Routes:
  Network Address          Netmask  Gateway Address  Metric
          0.0.0.0          0.0.0.0      192.168.0.1  Default
===========================================================================
''';

// The same table in a Russian Windows: headings and "On-link" are translated, the rows are not.
const _routePrintRussian = '''
Таблица маршрутов IPv4
===========================================================================
Активные маршруты:
Сетевой адрес           Маска сети      Адрес шлюза       Интерфейс  Метрика
          0.0.0.0          0.0.0.0     192.0.2.1     192.0.2.4     25
          0.0.0.0        128.0.0.0         On-link      10.233.233.2      1
''';

const _netshInterfaces = '''

Idx     Met         MTU          State                Name
---  ----------  ----------  ------------  ---------------------------
  1          75  4294967295  connected     Loopback Pseudo-Interface 1
  6           1        1500  connected     Ethernet
 47           1       65535  connected     DualityTunnel
 12          25        1500  disconnected  Wi-Fi 2

''';

void main() {
  group('parseDefaultRoute', () {
    test('takes the default route with the lowest metric', () {
      final route = parseDefaultRoute(_routePrint)!;
      expect(route.gateway, '192.0.2.1');
      expect(route.interfaceAddress, '192.0.2.4');
      expect(route.metric, 25);
    });

    test('ignores the half routes of the tunnel and the persistent routes', () {
      final route = parseDefaultRoute(_routePrint, excluded: {'192.0.2.4'})!;
      expect(route.interfaceAddress, '192.168.1.20');
    });

    test('reads a translated table', () {
      expect(parseDefaultRoute(_routePrintRussian)!.interfaceAddress, '192.0.2.4');
    });

    test('is null without a default route', () {
      expect(parseDefaultRoute('Active Routes:\nNone\n'), isNull);
    });
  });

  test('parseInterfaceIndexes reads names with spaces', () {
    expect(parseInterfaceIndexes(_netshInterfaces), {
      'Loopback Pseudo-Interface 1': 1,
      'Ethernet': 6,
      'DualityTunnel': 47,
      'Wi-Fi 2': 12,
    });
  });

  test('interfaceNameFor finds the adapter of an address', () {
    const interfaces = [
      NamedInterface('Ethernet', ['192.0.2.4']),
      NamedInterface('Wi-Fi', ['192.168.1.20', '10.0.0.5']),
    ];
    expect(interfaceNameFor('10.0.0.5', interfaces), 'Wi-Fi');
    expect(interfaceNameFor('10.9.9.9', interfaces), isNull);
  });

  test('leftoverXrayAdapters takes Xray-core adapters only, whatever the language of the labels', () {
    const output = '''
Utilitaire PnP Microsoft

ID d’instance :             SWD\\WINTUN\\{11111111-2222-3333-4444-555555555555}
Description de l’appareil : Xray Tunnel
Nom de classe :             Net

ID d’instance :             SWD\\WINTUN\\{66666666-7777-8888-9999-000000000000}
Description de l’appareil : WireGuard Tunnel

ID d’instance :             PCI\\VEN_1AF4&DEV_1041\\3&1
Description de l’appareil : Red Hat VirtIO Ethernet Adapter
''';
    expect(leftoverXrayAdapters(output), [r'SWD\WINTUN\{11111111-2222-3333-4444-555555555555}']);
    expect(leftoverXrayAdapters('No devices were found on the system.'), isEmpty);
  });

  test('leftoverXrayAdapters reads the instance ids as pnputil writes them (SWD\\Wintun\\)', () {
    // As pnputil wrote it in the Windows 11 of the tunnel test; Get-PnpDevice writes SWD\\WINTUN\\.
    const output = '''
Microsoft PnP Utility

Instance ID:                SWD\\Wintun\\{A687F6B6-9E22-4A15-9D5C-0C5D4AA44040}
Device Description:         Xray Tunnel
Class Name:                 Net
Class GUID:                 {4d36e972-e325-11ce-bfc1-08002be10318}
Manufacturer Name:          WireGuard LLC
Status:                     Disconnected
Driver Name:                oem11.inf
''';
    expect(leftoverXrayAdapters(output), [r'SWD\Wintun\{A687F6B6-9E22-4A15-9D5C-0C5D4AA44040}']);
  });

  test('listsXrayProcess: an xray.exe in the tasklist output, or the "no tasks" line', () {
    expect(listsXrayProcess('"xray.exe","5008","Console","1","41,208 K"\r\n'), isTrue);
    expect(listsXrayProcess('INFO: No tasks are running which match the specified criteria.\r\n'), isFalse);
    expect(listsXrayProcess('"duality.exe","3172","Console","1","150,000 K"'), isFalse);
  });

  test('hasHalfRoutes needs both halves through the tunnel address', () {
    const both = '''
          0.0.0.0          0.0.0.0     192.0.2.1       192.0.2.4      2
          0.0.0.0        128.0.0.0         On-link      10.233.233.2      2
        128.0.0.0        128.0.0.0         On-link      10.233.233.2      2
''';
    expect(hasHalfRoutes(both, '10.233.233.2'), isTrue);
    expect(hasHalfRoutes(both.split('\n').take(2).join('\n'), '10.233.233.2'), isFalse);
    expect(hasHalfRoutes(both, '10.9.9.9'), isFalse);
  });
}
