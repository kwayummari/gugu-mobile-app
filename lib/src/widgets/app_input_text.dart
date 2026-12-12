import 'package:flutter/material.dart';
import 'package:gugu/src/utils/constants/app_const.dart';

class AppInputText extends StatelessWidget {
  final TextEditingController? textfieldcontroller;
  final String? label;
  final Icon? icon;
  final Color? fillcolor, textsColor;
  final IconButton? suffixicon;
  final bool obscure, ispassword, isemail, requiredField, isSearch;
  final bool? enabled, isPhone;
  final double? circle;
  final FontWeight? labelWeight;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final FormFieldValidator<String>? validate;
  final ValueChanged<String>? onChange;
  const AppInputText({
    super.key,
    this.textfieldcontroller,
    this.label,
    this.icon,
    this.fillcolor,
    this.textsColor,
    this.suffixicon,
    this.obscure = false,
    this.ispassword = false,
    this.isemail = false,
    this.requiredField = true,
    this.isSearch = false,
    this.enabled,
    this.isPhone,
    this.circle,
    this.labelWeight,
    this.keyboardType,
    this.textInputAction,
    this.validate,
    this.onChange,
  });
  factory AppInputText.search({
    Key? key,
    required TextEditingController controller,
    required ValueChanged<String> onChanged,
    String label = 'Search',
  }) => AppInputText(
    key: key,
    textfieldcontroller: controller,
    label: label,
    onChange: onChanged,
    isSearch: true,
    requiredField: false,
    icon: const Icon(Icons.search),
    textInputAction: TextInputAction.search,
    suffixicon:
        controller.text.isEmpty
            ? null
            : IconButton(
              tooltip: 'Clear search',
              icon: const Icon(Icons.close),
              onPressed: () {
                controller.clear();
                onChanged('');
              },
            ),
  );
  String? _validate(String? value) {
    if (validate != null) return validate!(value);
    if (isSearch || !requiredField && (value == null || value.trim().isEmpty)) {
      return null;
    }
    final text = value ?? '';
    if (text.trim().isEmpty) return 'This field cannot be empty';
    if (isemail &&
        !RegExp(r'^[\w.+-]+@[\w.-]+\.[a-zA-Z]{2,}$').hasMatch(text.trim())) {
      return 'Please enter a valid email address';
    }
    if (isPhone == true &&
        !RegExp(r'^\+?\d[\d\s-]{7,28}$').hasMatch(text.trim())) {
      return 'Please enter a valid phone number';
    }
    if (ispassword &&
        !RegExp(
          r'^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[^a-zA-Z0-9]).{8,}$',
        ).hasMatch(text)) {
      return 'Use at least 8 characters, uppercase, lowercase, a number and a symbol';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => TextFormField(
    enabled: enabled ?? true,
    controller: textfieldcontroller,
    style: TextStyle(
      color: textsColor ?? Theme.of(context).colorScheme.onSurface,
      fontSize: 16,
    ),
    onChanged: onChange,
    obscureText: obscure,
    keyboardType:
        keyboardType ??
        (isPhone == true
            ? TextInputType.phone
            : isemail
            ? TextInputType.emailAddress
            : TextInputType.text),
    textInputAction: textInputAction,
    autocorrect: !isSearch && !isemail && isPhone != true && !obscure,
    decoration: InputDecoration(
      labelText: label,
      labelStyle: TextStyle(fontWeight: labelWeight),
      filled: true,
      fillColor: fillcolor ?? Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(circle ?? 12),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(circle ?? 12),
        borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(circle ?? 12),
        borderSide: BorderSide(color: AppConst.primary, width: 1.5),
      ),
      prefixIcon: icon,
      suffixIcon: suffixicon,
    ),
    validator: _validate,
  );
}
