import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:spendly/widgets/animated_calendar_picker.dart';

class DatePickerButton extends StatefulWidget {
  const DatePickerButton({
    super.key,
    required this.datePickerButton,
    required this.onDateSelected,
  });

  final DateTime? datePickerButton;
  final Function(DateTime) onDateSelected;

  @override
  State<DatePickerButton> createState() => _DatePickerButtonState();
}

class _DatePickerButtonState extends State<DatePickerButton> {
  late DateTime? _datePickerButton;

  @override
  void initState() {
    super.initState();
    _datePickerButton = widget.datePickerButton;
  }

  @override
  Widget build(BuildContext context) {
    return buildDatePickerButton(context);
  }

  Widget buildDatePickerButton(BuildContext context) {
    final formattedDate = _datePickerButton != null
        ? DateFormat('dd MMM yyyy').format(_datePickerButton!)
        : 'Select Due Date';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final pickedDate = await AnimatedCalendarPicker.showSingleDate(
            context: context,
            initialDate: _datePickerButton ?? DateTime.now(),
            firstDate: DateTime(2015),
            lastDate: DateTime(2035),
            title: 'Select Due Date',
            accentColor: Colors.indigo.shade500,
          );
          if (pickedDate != null) {
            setState(() {
              _datePickerButton = pickedDate;
            });
            widget.onDateSelected(pickedDate); // <--- send back to parent
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                spreadRadius: 1,
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(Icons.calendar_today_outlined,
                  color: Colors.indigo.shade500),
              const SizedBox(width: 16),
              Expanded(
                child: Text(formattedDate,
                    style: TextStyle(
                        fontSize: 16, color: Colors.blueGrey.shade700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
