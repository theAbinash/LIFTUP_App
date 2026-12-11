import 'package:flutter/material.dart';
import 'package:liftup/core/theme/theme_extensions.dart';

class CustomTextformfield extends StatefulWidget  {

  final TextEditingController controller;
  final TextInputType? keyboardType;
  final String? Function(String?)? validation;
  final bool? isObscureText;
  final String? obscuringCharacter;
  final String? hintText;
  final TextStyle? hintStyle;
  final TextStyle? labelStyle;
  final TextStyle? textStyle;
  final Function(String)? onChanged;
  
  const CustomTextformfield({
    super.key,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.validation,
    this.isObscureText = false,
    this.obscuringCharacter = "*",
    this.hintText,
    this.hintStyle,
    this.labelStyle,
    this.textStyle,
    this.onChanged
  });

  @override
  State<CustomTextformfield> createState() => _CustomTextformfieldState();
}

class _CustomTextformfieldState extends State<CustomTextformfield> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TextFormField(
      controller: widget.controller,
      keyboardType: widget.keyboardType,
      style: theme.textTheme.bodyLarge,
      obscureText: widget.isObscureText!,
      validator: widget.validation,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        border: const UnderlineInputBorder(),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: context.app.border),
        ),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: context.colors.primary, width: 2),
        ),
        hintText: widget.hintText,
        hintStyle: widget.hintStyle ??
            TextStyle(
              color: context.app.textSecondary,
              fontSize: 15,
            ),
      ),
    );
  }
}