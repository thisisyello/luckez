import 'package:flutter/material.dart';
import 'package:luckez/models/saved_lotto_number.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/theme/app_layout.dart';
import 'package:luckez/widgets/my_numbers/lotto_round_selector.dart';
import 'package:luckez/widgets/my_numbers/saved_lotto_number_card.dart';

typedef SavedNumbersUpdated = Future<bool> Function(
    String id, List<int> numbers);

class MyNumbersPage extends StatefulWidget {
  const MyNumbersPage({
    super.key,
    required this.savedNumbers,
    required this.activeRound,
    required this.onTogglePurchased,
    required this.onUpdateSavedNumbers,
    required this.onDeleteSavedNumber,
  });

  final List<SavedLottoNumber> savedNumbers;
  final int activeRound;
  final Future<bool> Function(String) onTogglePurchased;
  final SavedNumbersUpdated onUpdateSavedNumbers;
  final Future<bool> Function(String) onDeleteSavedNumber;

  @override
  State<MyNumbersPage> createState() => _MyNumbersPageState();
}

class _MyNumbersPageState extends State<MyNumbersPage> {
  late int selectedRound;

  @override
  void initState() {
    super.initState();
    selectedRound = widget.activeRound;
  }

  @override
  void didUpdateWidget(MyNumbersPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.activeRound != widget.activeRound) {
      selectedRound = widget.activeRound;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedRoundNumbers = widget.savedNumbers
        .where((savedNumber) => savedNumber.round == selectedRound)
        .toList();

    return ColoredBox(
      color: const Color(0xffF7F7F8),
      child: SafeArea(
        top: false,
        bottom: false,
        child: PageContentWidth(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: LottoRoundSelector(
                  selectedRound: selectedRound,
                  activeRound: widget.activeRound,
                  onRoundSelected: (round) {
                    setState(() {
                      selectedRound = round;
                    });
                  },
                ),
              ),
              Expanded(
                child: _SavedNumbersList(
                  savedNumbers: selectedRoundNumbers,
                  emptyMessage: '$selectedRound회에 저장한 번호가 없습니다',
                  onTogglePurchased: widget.onTogglePurchased,
                  onUpdateSavedNumbers: widget.onUpdateSavedNumbers,
                  onDeleteSavedNumber: widget.onDeleteSavedNumber,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SavedNumbersList extends StatelessWidget {
  const _SavedNumbersList({
    required this.savedNumbers,
    required this.emptyMessage,
    required this.onTogglePurchased,
    required this.onUpdateSavedNumbers,
    required this.onDeleteSavedNumber,
  });

  final List<SavedLottoNumber> savedNumbers;
  final String emptyMessage;
  final Future<bool> Function(String) onTogglePurchased;
  final SavedNumbersUpdated onUpdateSavedNumbers;
  final Future<bool> Function(String) onDeleteSavedNumber;

  @override
  Widget build(BuildContext context) {
    if (savedNumbers.isEmpty) {
      return Center(
        child: Text(
          emptyMessage,
          style: const TextStyle(color: greyColor, fontSize: 16),
        ),
      );
    }
    final reversedNumbers = savedNumbers.reversed.toList();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
      itemCount: reversedNumbers.length,
      itemBuilder: (context, index) {
        final savedNumber = reversedNumbers[index];
        return SavedLottoNumberCard(
          key: ValueKey(savedNumber.id),
          savedNumber: savedNumber,
          onTogglePurchased: () => onTogglePurchased(savedNumber.id),
          onUpdateNumbers: (numbers) =>
              onUpdateSavedNumbers(savedNumber.id, numbers),
          onDelete: () => onDeleteSavedNumber(savedNumber.id),
        );
      },
    );
  }
}
