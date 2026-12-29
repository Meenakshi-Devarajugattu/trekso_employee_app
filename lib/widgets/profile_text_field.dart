import 'package:flutter/material.dart';

/// Reusable text field used on the employee profile edit form.
///
/// When [readOnly] is true the field is styled as a locked, non-editable value
/// so identity fields can be shown separately from editable contact details.
class ProfileTextField extends StatelessWidget {
  const ProfileTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.prefixIcon,
    this.suffixIcon,
    this.keyboardType = TextInputType.text,
    this.textInputAction,
    this.validator,
    this.onChanged,
    this.readOnly = false,
    this.enabled = true,
    this.maxLines = 1,
    this.maxLength,
    this.helperText,
    this.errorText,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final bool readOnly;
  final bool enabled;
  final int maxLines;
  final int? maxLength;
  final String? helperText;

  /// Server-side validation message shown below the field.
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditable = enabled && !readOnly;

    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      enabled: isEditable,
      keyboardType: readOnly ? TextInputType.text : keyboardType,
      textInputAction: textInputAction,
      validator: readOnly ? null : validator,
      onChanged: readOnly ? null : onChanged,
      maxLines: readOnly ? 1 : maxLines,
      maxLength: maxLength,
      style: readOnly
          ? theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            )
          : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: readOnly ? null : hint,
        errorText: readOnly ? null : errorText,
        helperText: helperText,
        helperMaxLines: 2,
        counterText: '',
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 20) : null,
        suffixIcon: readOnly
            ? Icon(
                Icons.lock_outline,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              )
            : suffixIcon,
        filled: true,
        fillColor: readOnly
            ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55)
            : Colors.white,
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.8),
          ),
        ),
      ),
    );
  }
}
