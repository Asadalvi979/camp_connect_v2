import 'dart:async';

import 'package:flutter/material.dart';

import '../features/community_composer.dart';
import '../features/mentorship_form.dart';
import '../features/projects.dart';
import 'draft_editor.dart';
import '../features/resource_editor.dart';
import 'session.dart';
import 'store.dart';

// Offered only after a live member verification in this process and an observed transport failure.
bool temporaryTransportFailure(Object? e) {
  final message = e.toString().toLowerCase();
  return e is TimeoutException ||
      [
        'socketexception',
        'clientexception',
        'failed to fetch',
        'connection refused',
        'connection reset',
        'network is unreachable',
        'timeout',
      ].any(message.contains);
}

class OfflineDrafts extends StatelessWidget {
  const OfflineDrafts({super.key});
  @override
  Widget build(BuildContext context) => FutureBuilder<List<DraftData>>(
    future: Future.sync(() => DeviceSession.current.drafts()),
    builder: (context, snapshot) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final draft in snapshot.data ?? <DraftData>[])
          if(!['mentorshipDecision','projectDecision','projectLifecycle','projectMembership','directRequest'].contains(draft.kind)) TextButton(
            onPressed: () => draft.kind=='directMessage' ? _editMessage(context,draft) : draft.kind=='projectApplication' ? openProjectApplication(context,{'id':draft.fields['id'],'roles':draft.fields['advertisedRoles'],'title':draft.fields['title']},offline:true) : draft.kind=='mentorship' ? openMentorshipForm(context,{'id':draft.fields['mentorId'],'name':draft.fields['mentorName']},offline:true) : draft.kind == 'resource'
                ? Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ResourceEditor(localDraftId: draft.id, offline: true),
                    ),
                  )
                : draft.kind == 'project'
                ? openProjectDraft(context, offline: true)
                : openPostDraft(
                    context,
                    draft.fields['communityId'],
                    localDraftId: draft.id,
                    offline: true,
                  ),
            child: Text('Edit local ${draft.kind} draft'),
          ),
      ],
    ),
  );
}

Future<void> _editMessage(BuildContext context,DraftData draft) async {
  final editor=await DraftEditor.open(draft.kind,draft.id);
  if (!context.mounted){editor.dispose();return;}
  final controller=TextEditingController(text:draft.fields['content'] as String?);
  try {
    await showDialog<void>(context:context,builder:(c)=>AlertDialog(
      title:const Text('Message draft'),
      content:TextField(controller:controller,readOnly:editor.unconfirmed,maxLength:3000,minLines:3,maxLines:5,
        decoration:InputDecoration(labelText:'Message',helperText:editor.unconfirmed?'Reconnect to check the original receipt.':'Saved on this device. Reconnect to send.'),
        onChanged:(value)=>editor.change({...draft.fields,'content':value})),
      actions:[TextButton(onPressed:()async{await editor.flush();if(c.mounted)Navigator.pop(c);},child:const Text('Done'))],
    ));
  }finally{await editor.flush();editor.dispose();}
}
