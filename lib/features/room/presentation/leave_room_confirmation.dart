import 'package:flutter/material.dart';

import '../../../core/localization/localization_extension.dart';

Future<bool> confirmLeaveRoom(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.leaveRoomConfirmation),
        content: Text(context.l10n.leaveRoomExplanation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            key: const Key('confirm-leave-room'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.leaveRoom),
          ),
        ],
      ),
    ) ??
    false;
