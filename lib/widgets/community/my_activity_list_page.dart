import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/theme/app_layout.dart';
import 'package:luckez/widgets/community/activity_list_states.dart';
import 'package:luckez/widgets/community/community_session_gate.dart';

class MyActivityListPage<T> extends StatefulWidget {
  const MyActivityListPage({
    super.key,
    required this.ownerId,
    required this.session,
    required this.source,
    required this.watchItems,
    required this.title,
    required this.errorMessage,
    required this.emptyMessage,
    required this.emptyIcon,
    required this.itemBuilder,
    this.skeletonSecondaryWidth = 180,
  });

  final String ownerId;
  final ValueListenable<SessionState> session;
  final Object source;
  final Stream<List<T>> Function(String userId) watchItems;
  final String title;
  final String errorMessage;
  final String emptyMessage;
  final IconData emptyIcon;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final double skeletonSecondaryWidth;

  @override
  State<MyActivityListPage<T>> createState() => _MyActivityListPageState<T>();
}

class _MyActivityListPageState<T> extends State<MyActivityListPage<T>> {
  Stream<List<T>>? _stream;
  String? _sessionUserId;
  int _bindingRevision = 0;

  @override
  void initState() {
    super.initState();
    _bindStream();
    widget.session.addListener(_handleSessionChange);
  }

  void _bindStream() {
    _sessionUserId = widget.session.value.userId;
    _stream = _sessionUserId == widget.ownerId
        ? widget.watchItems(widget.ownerId)
        : null;
    // 조회 대상이 바뀌면 이전 목록의 스냅샷을 새 구독에 재사용하지 않습니다.
    _bindingRevision++;
  }

  void _handleSessionChange() {
    if (_sessionUserId != widget.session.value.userId) {
      setState(_bindStream);
    }
  }

  @override
  void didUpdateWidget(MyActivityListPage<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(_handleSessionChange);
      widget.session.addListener(_handleSessionChange);
    }
    // 빌드마다 생성될 수 있는 콜백이 아니라 저장소와 계정의 변경으로 재연결합니다.
    if (oldWidget.ownerId != widget.ownerId ||
        oldWidget.source != widget.source ||
        oldWidget.session != widget.session) {
      _bindStream();
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_handleSessionChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CommunitySessionGate(
        session: widget.session,
        ownerId: widget.ownerId,
        title: widget.title,
        builder: (context, _) => Scaffold(
          backgroundColor: const Color(0xffF7F7F8),
          appBar: AppBar(
            title: Text(widget.title,
                style: const TextStyle(
                    color: blackColor, fontWeight: FontWeight.w800)),
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: const IconThemeData(color: blackColor),
          ),
          body: SafeArea(
            top: false,
            child: PageContentWidth(
              child: StreamBuilder<List<T>>(
                key: ValueKey(_bindingRevision),
                stream: _stream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return ActivitySkeletonList(
                        secondaryWidth: widget.skeletonSecondaryWidth);
                  }
                  if (snapshot.hasError) {
                    return ActivityStateMessage(
                      icon: Icons.cloud_off_outlined,
                      message: widget.errorMessage,
                    );
                  }
                  final items = snapshot.data ?? <T>[];
                  if (items.isEmpty) {
                    return ActivityStateMessage(
                        icon: widget.emptyIcon, message: widget.emptyMessage);
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        widget.itemBuilder(context, items[index]),
                  );
                },
              ),
            ),
          ),
        ),
      );
}
