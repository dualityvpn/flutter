import 'package:flutter/material.dart';

class CheckboxRow extends StatelessWidget {
  final bool value;
  final ValueChanged<bool?> onChanged;
  final VoidCallback? onPressed;
  final Widget child;

  const CheckboxRow({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onPressed,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: value,
            onChanged: onChanged,
          ),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: onPressed == null
                  ? child
                  : GestureDetector(
                      onTap: onPressed,
                      behavior: HitTestBehavior.translucent,
                      child: child,
                    ),
            ),
          ),
          const SizedBox(width: 12.0),
        ],
      ),
    );
  }
}
