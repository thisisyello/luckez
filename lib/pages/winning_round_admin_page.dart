import 'package:flutter/material.dart';
import 'package:luckez/models/lotto_winning_round.dart';
import 'package:luckez/services/lotto_round_date_service.dart';
import 'package:luckez/services/winning_round_input_parser.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/theme/app_layout.dart';
import 'package:luckez/widgets/app_button.dart';
import 'package:luckez/widgets/app_card.dart';

class WinningRoundAdminPage extends StatefulWidget {
  const WinningRoundAdminPage({
    super.key,
    required this.initialRound,
    required this.isRoundRegistered,
    required this.onSubmit,
  });

  final int initialRound;
  final bool Function(int round) isRoundRegistered;
  final Future<void> Function(LottoWinningRound winningRound) onSubmit;

  @override
  State<WinningRoundAdminPage> createState() => _WinningRoundAdminPageState();
}

class _WinningRoundAdminPageState extends State<WinningRoundAdminPage> {
  static final _roundDateService = LottoRoundDateService();
  static const _inputParser = WinningRoundInputParser();

  late final TextEditingController _roundController;
  late final TextEditingController _numbersController;
  late final TextEditingController _bonusController;
  late final TextEditingController _drawDateController;
  var _isSaving = false;

  @override
  void initState() {
    super.initState();

    _roundController =
        TextEditingController(text: widget.initialRound.toString());
    _numbersController = TextEditingController();
    _bonusController = TextEditingController();
    _drawDateController = TextEditingController(
      text: _formatDate(_roundDateService.getDrawDate(widget.initialRound)),
    );
  }

  @override
  void dispose() {
    _roundController.dispose();
    _numbersController.dispose();
    _bonusController.dispose();
    _drawDateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF7F7F8),
      appBar: AppBar(
        title: const Text(
          '당첨번호 등록',
          style: TextStyle(
            color: blackColor,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: blackColor),
      ),
      body: SafeArea(
        top: false,
        child: PageContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              const _NoticeCard(),
              const SizedBox(height: 14),
              _AdminTextField(
                enabled: !_isSaving,
                controller: _roundController,
                label: '회차',
                hintText: '1238',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              _AdminTextField(
                enabled: !_isSaving,
                controller: _numbersController,
                label: '당첨번호 6개',
                hintText: '3, 11, 18, 24, 37, 42',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              _AdminTextField(
                enabled: !_isSaving,
                controller: _bonusController,
                label: '보너스 번호',
                hintText: '7',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              _AdminTextField(
                enabled: !_isSaving,
                controller: _drawDateController,
                label: '추첨일',
                hintText: '2026.08.22',
                keyboardType: TextInputType.datetime,
              ),
              const SizedBox(height: 18),
              AppButton.primary(
                label: '등록하기',
                onPressed: _isSaving ? null : _submit,
                isLoading: _isSaving,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    final LottoWinningRound winningRound;
    try {
      winningRound = _inputParser.parse(
        roundText: _roundController.text,
        numbersText: _numbersController.text,
        bonusNumberText: _bonusController.text,
        drawDateText: _drawDateController.text,
      );
    } on WinningRoundInputException catch (error) {
      _showMessage(_inputErrorMessage(error.error));
      return;
    }

    setState(() => _isSaving = true);
    try {
      if (widget.isRoundRegistered(winningRound.round)) {
        final shouldUpdate = await _confirmUpdate(winningRound.round);
        if (!mounted || !shouldUpdate) return;
      }
      await widget.onSubmit(winningRound);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) _showMessage('당첨번호 등록에 실패했어요');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _inputErrorMessage(WinningRoundInputError error) => switch (error) {
        WinningRoundInputError.invalidRound => '회차를 확인해주세요',
        WinningRoundInputError.invalidNumberCount => '당첨번호는 6개를 입력해주세요',
        WinningRoundInputError.invalidNumberFormat =>
          '당첨번호는 쉼표나 공백으로 구분한 정수로 입력해주세요',
        WinningRoundInputError.numberOutOfRange => '번호는 1부터 45까지만 입력할 수 있어요',
        WinningRoundInputError.duplicateNumbers => '당첨번호에 중복이 있어요',
        WinningRoundInputError.invalidBonusNumber => '보너스 번호를 확인해주세요',
        WinningRoundInputError.duplicateBonusNumber => '보너스 번호가 당첨번호와 중복돼요',
        WinningRoundInputError.invalidDrawDate =>
          '실제 존재하는 추첨일을 2026.08.22 형식으로 입력해주세요',
      };

  Future<bool> _confirmUpdate(int round) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('$round회는 이미 등록되어 있어요'),
          content: const Text('입력한 내용으로 기존 당첨번호를 수정할까요?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('수정하기'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}.${_twoDigits(date.month)}.${_twoDigits(date.day)}';
  }

  String _twoDigits(int value) {
    return value.toString().padLeft(2, '0');
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      padding: EdgeInsets.all(14),
      showShadow: false,
      child: Text(
        '임시 등록 화면입니다. 회원 등급 구조가 생기면 관리자만 접근하도록 바꿀 예정입니다.',
        style: TextStyle(
          color: greyColor,
          fontSize: 13,
          height: 1.4,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AdminTextField extends StatelessWidget {
  const _AdminTextField({
    required this.controller,
    required this.enabled,
    required this.label,
    required this.hintText,
    required this.keyboardType,
  });

  final TextEditingController controller;
  final bool enabled;
  final String label;
  final String hintText;
  final TextInputType keyboardType;

  @override
  Widget build(BuildContext context) {
    return TextField(
      enabled: enabled,
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        filled: true,
        fillColor: whiteColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xffE6E6E8)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xffE6E6E8)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: mainColor, width: 1.4),
        ),
      ),
    );
  }
}
