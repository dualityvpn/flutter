part of 'package:duality/features/referral/presentation/pages/referral_page.dart';

mixin ReferralPageMixin on State<ReferralPage> {
  late final AppsFlyerService _appsFlyerService;
  late final AppUser _appUser;

  @override
  void initState() {
    super.initState();
    _appsFlyerService = getIt<AppsFlyerService>();
    _appUser = getIt<AppUser>();
  }

  Future<void> shareLink() async {
    final String? referralLink = await _genereateReferralLink();

    if (referralLink?.isEmpty ?? true) {
      return;
    }

    await SharePlus.instance.share(
      ShareParams(
        uri: Uri.parse(referralLink!),
        subject: S.current.referralShareSubject,
        title: S.current.referralShareInvitationTitle,
      ),
    );

    await _appsFlyerService.trackInviteSent(method: AppsFlyerConfig.inviteMethodLink);
  }

  Future<void> shareQr() async {
    final String? referralLink = await _genereateReferralLink();

    if (referralLink?.isEmpty ?? true) {
      return;
    }

    // The QR version is chosen to fit the link length (a long AppsFlyer link does not fit in version 10)
    final QrCode qrCode = QrCode.fromData(
      data: referralLink!,
      errorCorrectLevel: QrErrorCorrectLevel.L,
    );

    final QrImage qrImage = QrImage(qrCode);

    // Convert the QrImage to an XFile
    final XFile? qrFile = await _convertQrImageToXFile(qrImage);

    if (qrFile == null) {
      return;
    }

    await SharePlus.instance.share(
      ShareParams(
        files: [qrFile],
        subject: S.current.referralShareSubject,
      ),
    );

    await _appsFlyerService.trackInviteSent(method: AppsFlyerConfig.inviteMethodQr);
  }

  /// Converts a QrImage to an XFile
  Future<XFile?> _convertQrImageToXFile(QrImage qrImage) async {
    try {
      // Get the temporary directory
      final Directory tempDir = await getTemporaryDirectory();
      final String fileName = 'qr_code_${DateTime.now().millisecondsSinceEpoch}.png';
      final String filePath = '${tempDir.path}/$fileName';

      // Create the QR code image
      const int size = 200; // Image size
      final Uint8List imageData = await _generateQrImageData(qrImage, size);

      // Create the file
      final File file = File(filePath);
      await file.writeAsBytes(imageData);

      // Return the XFile
      return XFile(filePath);
    } catch (e) {
      print('❌ Error converting QrImage to XFile: $e');
      return null;
    }
  }

  /// Generates the QR code image data as a Uint8List
  ///
  /// Builds the pixels directly from the QrImage and converts them to PNG through ui.Image
  Future<Uint8List> _generateQrImageData(QrImage qrImage, int size) async {
    // Generate the QR code pixels
    final List<int> pixels = [];

    for (int y = 0; y < size; y++) {
      for (int x = 0; x < size; x++) {
        // Compute the matching coordinates in the QR code
        final int qrX = (x * qrImage.moduleCount / size).floor();
        final int qrY = (y * qrImage.moduleCount / size).floor();

        // Check whether the pixel should be black
        if (qrImage.isDark(qrY, qrX)) {
          pixels.addAll([0, 0, 0, 255]); // Black pixel (RGBA)
        } else {
          pixels.addAll([255, 255, 255, 255]); // White pixel (RGBA)
        }
      }
    }

    // Create the image from the pixels
    final ui.Image image = await _createImageFromPixels(pixels, size, size);
    final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);

    return byteData?.buffer.asUint8List() ?? Uint8List(0);
  }

  /// Creates an image from a pixel array
  Future<ui.Image> _createImageFromPixels(List<int> pixels, int width, int height) async {
    final ui.ImmutableBuffer buffer = await ui.ImmutableBuffer.fromUint8List(
      Uint8List.fromList(pixels),
    );

    final ui.ImageDescriptor descriptor = ui.ImageDescriptor.raw(
      buffer,
      width: width,
      height: height,
      pixelFormat: ui.PixelFormat.rgba8888,
    );

    final ui.Codec codec = await descriptor.instantiateCodec();
    final ui.FrameInfo frameInfo = await codec.getNextFrame();

    return frameInfo.image;
  }

  Future<String?> _genereateReferralLink() async {
    final String? userId = _appUser.profile?.userId;

    if (userId?.isEmpty ?? true) {
      return null;
    }

    final referralLink = await _appsFlyerService.generateReferralLink(userId!);

    if (referralLink.isEmpty) {
      return null;
    }

    return referralLink;
  }
}
