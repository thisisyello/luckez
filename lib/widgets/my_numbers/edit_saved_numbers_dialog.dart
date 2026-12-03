import 'package:flutter/material.dart';
import 'package:luckez/services/lotto_number_validator.dart';
import 'package:luckez/theme/app_colors.dart';

class EditSavedNumbersDialog extends StatefulWidget {
  const EditSavedNumbersDialog({super.key, required this.numbers});

  final List<int> numbers;

  @override
  State<EditSavedNumbersDialog> createState() => _EditSavedNumbersDialogState();
}

class _EditSavedNumbersDialogState extends State<EditSavedNumbersDialog> {
  static const _numberValidator = LottoNumberValidator();
  late final List<TextEditingController> controllers;
  String? errorText;

  @override
  void initState() {
    super.initState();
    controllers = [
      for (final number in widget.numbers)
        TextEditingController(text: number.toString().padLeft(2, '0')),
    ];
  }

  @override
  void dispose() {
    for (final controller in controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('저장번호 수정'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (final controller in controllers)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: TextField(
                      controller: controller,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 2,
                      decoration: const InputDecoration(
                        counterText: '',
                        isDense: true,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (errorText != null) ...[
            const SizedBox(height: 12),
            Text(
              errorText!,
              style: const TextStyle(
                color: redColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        TextButton(
          onPressed: _submit,
          child: const Text('저장'),
        ),
      ],
    );
  }

  void _submit() {
    final numbers = controllers
        .map((controller) => int.tryParse(controller.text.trim()))
        .toList();
    final error = _numberValidator.validate(numbers);
    if (error != null) {
      setState(() {
        errorText = switch (error) {
          LottoNumberValidationError.outOfRange => '번호는 1부터 45까지 입력해주세요',
          _ => '중복되지 않는 번호 6개를 입력해주세요',
        };
      });
      return;
    }
    final validNumbers = numbers.map((number) => number!).toList()..sort();
    Navigator.pop(context, validNumbers);
  }
}
