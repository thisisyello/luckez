import 'package:flutter/material.dart';
import 'package:luckez/models/lotto_winning_round.dart';
import 'package:luckez/services/lotto_round_date_service.dart';
import 'package:luckez/services/lotto_number_validator.dart';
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
  static const _numberValidator = LottoNumberValidator();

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
                controller: _roundController,
                label: '회차',
                hintText: '1238',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              _AdminTextField(
                controller: _numbersController,
                label: '당첨번호 6개',
                hintText: '3, 11, 18, 24, 37, 42',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              _AdminTextField(
                controller: _bonusController,
                label: '보너스 번호',
                hintText: '7',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              _AdminTextField(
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
    final round = int.tryParse(_roundController.text.trim());
    final numbers = _parseNumbers(_numbersController.text);
    final bonusNumber = int.tryParse(_bonusController.text.trim());
    final drawDate = _parseDate(_drawDateController.text.trim());

    final errorMessage = _validate(
      round: round,
      numbers: numbers,
      bonusNumber: bonusNumber,
      drawDate: drawDate,
    );

    if (errorMessage != null) {
      _showMessage(errorMessage);
      return;
    }

    final validRound = round!;
    final isRegisteredRound = widget.isRoundRegistered(validRound);

    if (isRegisteredRound) {
      final shouldUpdate = await _confirmUpdate(validRound);

      if (!shouldUpdate) {
        return;
      }
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await widget.onSubmit(
        LottoWinningRound(
          round: validRound,
          numbers: List<int>.from(numbers)..sort(),
          bonusNumber: bonusNumber!,
          drawDate: drawDate,
        ),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isSaving = false;
      });
      _showMessage('당첨번호 등록에 실패했어요');
      return;
    }

    if (!mounted) {
      return;
    }

    Navigator.of(context).pop();
  }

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

  List<int> _parseNumbers(String value) {
    return value
        .split(RegExp(r'[^0-9]+'))
        .where((part) => part.isNotEmpty)
        .map(int.parse)
        .toList();
  }

  DateTime? _parseDate(String value) {
    final match =
        RegExp(r'^(\d{4})[-.](\d{1,2})[-.](\d{1,2})$').firstMatch(value);

    if (match == null) {
      return null;
    }

    return DateTime(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  String? _validate({
    required int? round,
    required List<int> numbers,
    required int? bonusNumber,
    required DateTime? drawDate,
  }) {
    if (round == null || round <= 0) {
      return '회차를 확인해주세요';
    }

    final numberError = _numberValidator.validate(numbers);
    if (numberError != null) {
      return switch (numberError) {
        LottoNumberValidationError.invalidCount => '당첨번호는 6개를 입력해주세요',
        LottoNumberValidationError.outOfRange => '번호는 1부터 45까지만 입력할 수 있어요',
        _ => '당첨번호에 중복이 있어요',
      };
    }

    final bonusError =
        _numberValidator.validateBonusNumber(bonusNumber, numbers);
    if (bonusError != null) {
      return switch (bonusError) {
        LottoNumberValidationError.duplicateBonusNumber => '보너스 번호가 당첨번호와 중복돼요',
        _ => '보너스 번호를 확인해주세요',
      };
    }

    if (drawDate == null) {
      return '추첨일은 2026.08.22 형식으로 입력해주세요';
    }

    return null;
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
    required this.label,
    required this.hintText,
    required this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final String hintText;
  final TextInputType keyboardType;

  @override
  Widget build(BuildContext context) {
    return TextField(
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
