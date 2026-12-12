import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:luckez/models/session_state.dart';

class CommunitySessionGate extends StatelessWidget {
  const CommunitySessionGate(
      {super.key,
      required this.session,
      required this.ownerId,
      required this.title,
      required this.builder});

  final ValueListenable<SessionState> session;
  final String ownerId;
  final String title;
  final Widget Function(BuildContext context, SessionState state) builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<SessionState>(
        valueListenable: session,
        builder: (context, state, _) {
          if (state.userId != ownerId) {
            return Scaffold(
              appBar: AppBar(title: Text(title)),
              body: Center(
                  child:
                      Text(state.isLoggedIn ? '다른 계정으로 변경됐어요' : '로그인이 필요해요')),
            );
          }
          return builder(context, state);
        },
      );
}
