Duality VPN for Windows
=======================

This folder is the whole app. Nothing is installed elsewhere.

Starting
--------
1. Unpack the zip to a folder of your choice, for example Documents.
2. Open the folder "Duality VPN" and double-click duality.exe.
3. Windows SmartScreen may say that it protected your PC, because the app is not
   signed yet. Click "More info", then "Run anyway".
4. Windows asks whether the app may make changes to your device. Click "Yes".
   The app needs administrator rights to create its network adapter and to set
   the routes and DNS servers that send your traffic through the VPN.
5. Sign in with your Duality VPN account and press Connect.

What to know
------------
- Keep the window open while you use the VPN. Closing the app ends the VPN
  connection; your internet then works directly again.
- When the VPN connection is down (disconnected, or while it reconnects),
  traffic goes out directly. The app has no kill switch.
- Plans are bought on the website: the Premium and Upgrade buttons open it in
  your browser, already signed in.

Logs
----
If something does not work, these files help us:
  %LOCALAPPDATA%\Duality VPN\logs\app.log
  %LOCALAPPDATA%\Duality VPN\logs\tunnel.log
  %LOCALAPPDATA%\Duality VPN\logs\xray.log
(Type %LOCALAPPDATA%\Duality VPN\logs into the address bar of File Explorer.)
app.log leaves out sign-in codes, tokens and e-mail addresses. Send them to
support from the website.

If the internet does not work after the app ended
-------------------------------------------------
Restart Windows. Nothing the app sets on the network outlives a restart.

Removing
--------
1. Close the app.
2. Delete the folder "Duality VPN".
3. To remove your sign-in and settings too, delete the folders
   %APPDATA%\Duality VPN and %LOCALAPPDATA%\Duality VPN.

Licences
--------
Duality VPN is licensed under the GPL-3.0 (LICENSE-duality.txt). It includes
Xray-core (MPL-2.0, LICENSE-xray-core.txt), Wintun (prebuilt binaries licence
of WireGuard LLC, LICENSE-wintun.txt) and geo data (THIRD-PARTY-NOTICES.txt).
The licences of Flutter and the packages the app uses are in
data\flutter_assets\NOTICES.Z.
