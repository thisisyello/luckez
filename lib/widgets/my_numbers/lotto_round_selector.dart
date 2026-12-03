import 'package:flutter/material.dart';
import 'package:luckez/services/lotto_round_date_service.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/theme/app_layout.dart';
import 'package:luckez/widgets/app_button.dart';

class LottoRoundSelector extends StatelessWidget {
  const LottoRoundSelector({
    super.key,
    required this.selectedRound,
    required this.activeRound,
    required this.onRoundSelected,
    this.minRound = 1,
  });

  static const _roundDateService = LottoRoundDateService();

  final int selectedRound;
  final int activeRound;
  final int minRound;
  final ValueChanged<int> onRoundSelected;

  bool get canGoPrevious => selectedRound > minRound;
  bool get canGoNext => selectedRound < activeRound;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed:
                  canGoNext ? () => onRoundSelected(selectedRound + 1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            SizedBox(
              width: 120,
              child: TextButton(
                onPressed: () => _showRoundPicker(context),
                style: TextButton.styleFrom(
                  foregroundColor: blackColor,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text('$selectedRound회'),
              ),
            ),
            IconButton(
              onPressed: canGoPrevious
                  ? () => onRoundSelected(selectedRound - 1)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Text(
          _roundDateService.getDrawDateLabel(
            round: selectedRound,
            latestDrawRound: activeRound - 1,
          ),
          style: const TextStyle(
            color: greyColor,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Future<void> _showRoundPicker(BuildContext context) async {
    final round = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => _RoundPickerSheet(
        initialRound: selectedRound,
        minRound: minRound,
        maxRound: activeRound,
      ),
    );
    if (!context.mounted || round == null) return;
    onRoundSelected(round);
  }
}

class _RoundPickerSheet extends StatefulWidget {
  const _RoundPickerSheet({
    required this.initialRound,
    required this.minRound,
    required this.maxRound,
  });

  final int initialRound;
  final int minRound;
  final int maxRound;

  @override
  State<_RoundPickerSheet> createState() => _RoundPickerSheetState();
}

class _RoundPickerSheetState extends State<_RoundPickerSheet> {
  late final TextEditingController controller;
  String? errorText;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.initialRound.toString());
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bottomPadding = mediaQuery.viewInsets.bottom;
    final sheetHeight = mediaQuery.size.height * 0.5;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SizedBox(
        height: sheetHeight,
        child: Container(
          decoration: const BoxDecoration(
            color: whiteColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: SafeArea(
            top: false,
            child: PageContentWidth(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '회차 선택',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: blackColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: controller,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        suffixText: '회',
                        filled: true,
                        fillColor: const Color(0xffF7F7F8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: mainColor),
                        ),
                      ),
                      onSubmitted: (_) => _submit(),
                    ),
                    if (errorText != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorText!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: redColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    AppButton.primary(
                      label: '이동',
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () => Navigator.pop(context, widget.maxRound),
                      style: TextButton.styleFrom(
                        foregroundColor: greyColor,
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('현재 회차로 이동'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _submit() {
    final round = int.tryParse(controller.text.trim());

    if (round == null || round < widget.minRound || round > widget.maxRound) {
      setState(() {
        errorText = '${widget.minRound}회부터 ${widget.maxRound}회까지 입력해주세요';
      });
      return;
    }

    Navigator.pop(context, round);
  }
}
