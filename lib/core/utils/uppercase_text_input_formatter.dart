import 'package:flutter/services.dart';

class UpperCaseTextInputFormatter extends TextInputFormatter {
  const UpperCaseTextInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.composing.isCollapsed) {
      return newValue;
    }

    final upperText = newValue.text.toUpperCase();
    if (upperText == newValue.text) {
      return newValue;
    }

    int uppercaseOffset(int offset) {
      if (offset < 0) {
        return offset;
      }
      final boundedOffset = offset > newValue.text.length
          ? newValue.text.length
          : offset;
      return newValue.text.substring(0, boundedOffset).toUpperCase().length;
    }

    final selection = newValue.selection;
    final composing = newValue.composing;

    return newValue.copyWith(
      text: upperText,
      selection: TextSelection(
        baseOffset: uppercaseOffset(selection.baseOffset),
        extentOffset: uppercaseOffset(selection.extentOffset),
        affinity: selection.affinity,
        isDirectional: selection.isDirectional,
      ),
      composing: composing.isValid
          ? TextRange(
              start: uppercaseOffset(composing.start),
              end: uppercaseOffset(composing.end),
            )
          : composing,
    );
  }
}
