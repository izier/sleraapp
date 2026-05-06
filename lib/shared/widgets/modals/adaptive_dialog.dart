// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'dart:io' show Platform;
// import 'package:flutter/foundation.dart' show kIsWeb;
//
// class AdaptiveDialog extends StatelessWidget {
//   final String title;
//   final String content;
//   final List<AdaptiveDialogAction> actions;
//
//   const AdaptiveDialog({
//     super.key,
//     required this.title,
//     required this.content,
//     required this.actions,
//   });
//
//   static Future<T?> show<T>(
//     BuildContext context, {
//     required String title,
//     required String content,
//     required List<AdaptiveDialogAction> actions,
//   }) {
//     final isIOS = !kIsWeb && Platform.isIOS;
//     if (isIOS) {
//       return showCupertinoDialog<T>(
//         context: context,
//         builder: (context) => AdaptiveDialog(title: title, content: content, actions: actions),
//       );
//     }
//     return showDialog<T>(
//       context: context,
//       builder: (context) => AdaptiveDialog(title: title, content: content, actions: actions),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final isIOS = !kIsWeb && Platform.isIOS;
//
//     if (isIOS) {
//       return CupertinoAlertDialog(
//         title: Text(title),
//         content: Text(content),
//         actions: actions,
//       );
//     }
//
//     return AlertDialog(
//       title: Text(title),
//       content: Text(content),
//       actions: actions,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
//     );
//   }
// }
//
// class AdaptiveDialogAction extends StatelessWidget {
//   final Widget child;
//   final VoidCallback onPressed;
//   final bool isDestructive;
//   final bool isDefault;
//
//   const AdaptiveDialogAction({
//     super.key,
//     required this.child,
//     required this.onPressed,
//     this.isDestructive = false,
//     this.isDefault = false,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final isIOS = !kIsWeb && Platform.isIOS;
//
//     if (isIOS) {
//       return CupertinoDialogAction(
//         onPressed: onPressed,
//         isDestructiveAction: isDestructive,
//         isDefaultAction: isDefault,
//         child: child,
//       );
//     }
//
//     return TextButton(
//       onPressed: onPressed,
//       style: TextButton.styleFrom(
//         foregroundColor: isDestructive ? Theme.of(context).colorScheme.error : null,
//       ),
//       child: child,
//     );
//   }
// }
