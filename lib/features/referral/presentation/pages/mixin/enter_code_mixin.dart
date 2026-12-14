part of 'package:duality/features/referral/presentation/pages/enter_code_page.dart';

mixin EnterCodeMixin on State<EnterCodePage> {
  final TextEditingController codeController = TextEditingController();
  late final EnterCodeBloc _bloc;

  bool get codeIsTyped => codeController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _bloc = context.read<EnterCodeBloc>();
  }

  void redeem() {
    FocusScope.of(context).unfocus();
    _bloc.add(EnterCodeEvent.redeem(codeController.text));
  }

  @override
  void dispose() {
    codeController.dispose();
    super.dispose();
  }
}
