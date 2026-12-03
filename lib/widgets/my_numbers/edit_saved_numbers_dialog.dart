import 'package:flutter/material.dart';
import 'package:luckez/services/lotto_number_validator.dart';
import 'package:luckez/theme/app_colors.dart';

class EditSavedNumbersDialog extends StatefulWidget {
  const EditSavedNumbersDialog({
    super.key,
    required this.numbers,
    required this.onSave,
  });

  final List<int> numbers;
  final Future<bool> Function(List<int>) onSave;

  @override
  State<EditSavedNumbersDialog> createState() => _EditSavedNumbersDialogState();
}

class _EditSavedNumbersDialogState extends State<EditSavedNumbersDialog> {
  static const _numberValidator = LottoNumberValidator();
  late final List<TextEditingController> controllers;
  String? errorText;
  bool _isSaving = false;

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
    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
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
                        enabled: !_isSaving,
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
            onPressed: _isSaving ? null : () => Navigator.pop(context),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: _isSaving ? null : _submit,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('저장'),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (_isSaving) return;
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
    setState(() {
      _isSaving = true;
      errorText = null;
    });
    var saved = false;
    try {
      saved = await widget.onSave(validNumbers);
    } catch (_) {
      saved = false;
    }
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (saved) {
      Navigator.pop(context);
    } else {
      setState(() => errorText = '번호 수정에 실패했어요. 다시 시도해주세요');
    }
  }
}
