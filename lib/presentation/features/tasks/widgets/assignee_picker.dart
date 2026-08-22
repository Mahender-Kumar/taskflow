import 'package:flutter/material.dart';

import '../../../../domain/entities/org_member_info.dart';

/// `userId == null` means "unassigned" was chosen. The picker returns
/// `null` itself (not wrapped) only when the sheet was dismissed without a
/// selection — distinguished from an explicit "Unassigned" pick by wrapping
/// every real selection in [AssigneePickerResult].
class AssigneePickerResult {
  const AssigneePickerResult(this.userId);

  final String? userId;
}

Future<AssigneePickerResult?> showAssigneePicker(
  BuildContext context, {
  required List<OrgMemberInfo> members,
  required String? currentAssigneeId,
}) {
  return showModalBottomSheet<AssigneePickerResult>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Assign to', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_off_outlined)),
            title: const Text('Unassigned'),
            trailing: currentAssigneeId == null ? const Icon(Icons.check) : null,
            onTap: () => Navigator.of(context).pop(const AssigneePickerResult(null)),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: members.length,
              itemBuilder: (context, index) {
                final member = members[index];
                final selected = member.user.id == currentAssigneeId;
                return ListTile(
                  leading: CircleAvatar(
                    child: Text(member.user.name.isNotEmpty ? member.user.name[0].toUpperCase() : '?'),
                  ),
                  title: Text(member.user.name),
                  subtitle: Text(member.role.label),
                  trailing: selected ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.of(context).pop(AssigneePickerResult(member.user.id)),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
