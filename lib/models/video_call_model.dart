import 'dart:convert';

class VideoCall {
  final String id;
  final String callId;
  final CallType type;
  final List<String> participants;
  final String initiatorId;
  final String initiatorName;
  final DateTime startTime;
  final DateTime? endTime;
  final CallStatus status;
  final String? channelName;
  final String? token;
  final int? duration;
  final List<CallParticipant> callParticipants;
  final String? recordingUrl;
  final bool isRecording;
  final String chatRoomId;
  final int maxParticipants;

  VideoCall({
    required this.id,
    required this.callId,
    required this.type,
    required this.participants,
    required this.initiatorId,
    required this.initiatorName,
    required this.startTime,
    this.endTime,
    this.status = CallStatus.initiated,
    this.channelName,
    this.token,
    this.duration,
    this.callParticipants = const [],
    this.recordingUrl,
    this.isRecording = false,
    required this.chatRoomId,
    required this.maxParticipants,
  });

  VideoCall copyWith({
    String? id,
    String? callId,
    CallType? type,
    List<String>? participants,
    String? initiatorId,
    String? initiatorName,
    DateTime? startTime,
    DateTime? endTime,
    CallStatus? status,
    String? channelName,
    String? token,
    int? duration,
    List<CallParticipant>? callParticipants,
    String? recordingUrl,
    bool? isRecording,
    String? chatRoomId,
    int? maxParticipants,
  }) {
    return VideoCall(
      id: id ?? this.id,
      callId: callId ?? this.callId,
      type: type ?? this.type,
      participants: participants ?? this.participants,
      initiatorId: initiatorId ?? this.initiatorId,
      initiatorName: initiatorName ?? this.initiatorName,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      status: status ?? this.status,
      channelName: channelName ?? this.channelName,
      token: token ?? this.token,
      duration: duration ?? this.duration,
      callParticipants: callParticipants ?? this.callParticipants,
      recordingUrl: recordingUrl ?? this.recordingUrl,
      isRecording: isRecording ?? this.isRecording,
      chatRoomId: chatRoomId ?? this.chatRoomId,
      maxParticipants: maxParticipants ?? this.maxParticipants,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'callId': callId,
      'type': type.toString(),
      'participants': participants,
      'initiatorId': initiatorId,
      'initiatorName': initiatorName,
      'startTime': startTime.millisecondsSinceEpoch,
      'endTime': endTime?.millisecondsSinceEpoch,
      'status': status.toString(),
      'channelName': channelName,
      'token': token,
      'duration': duration,
      'callParticipants': callParticipants.map((p) => p.toMap()).toList(),
      'recordingUrl': recordingUrl,
      'isRecording': isRecording,
      'chatRoomId': chatRoomId,
      'maxParticipants': maxParticipants,
    };
  }

  factory VideoCall.fromMap(Map<String, dynamic> map) {
    return VideoCall(
      id: map['id'],
      callId: map['callId'],
      type: CallType.values.firstWhere(
        (e) => e.toString() == map['type'],
        orElse: () => CallType.voice,
      ),
      participants: List<String>.from(map['participants']),
      initiatorId: map['initiatorId'],
      initiatorName: map['initiatorName'],
      startTime: DateTime.fromMillisecondsSinceEpoch(map['startTime']),
      endTime: map['endTime'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['endTime'])
          : null,
      status: CallStatus.values.firstWhere(
        (e) => e.toString() == map['status'],
        orElse: () => CallStatus.initiated,
      ),
      channelName: map['channelName'],
      token: map['token'],
      duration: map['duration'],
      callParticipants: List<dynamic>.from(
        map['callParticipants'] ?? [],
      ).map((p) => CallParticipant.fromMap(p)).toList(),
      recordingUrl: map['recordingUrl'],
      isRecording: map['isRecording'] ?? false,
      chatRoomId: map['chatRoomId'] ?? '',
      maxParticipants: map['maxParticipants'] ?? 10,
    );
  }

  String toJson() => json.encode(toMap());
  factory VideoCall.fromJson(String source) =>
      VideoCall.fromMap(json.decode(source));

  // Helper methods
  bool get isGroupCall =>
      type == CallType.group_voice || type == CallType.group_video;
  bool get isVideoCall =>
      type == CallType.video || type == CallType.group_video;
  bool get isActive =>
      status == CallStatus.ongoing || status == CallStatus.ringing;
  int get participantCount => callParticipants.length;
  bool get hasEnded =>
      status == CallStatus.ended ||
      status == CallStatus.missed ||
      status == CallStatus.rejected;
}

class CallParticipant {
  final String userId;
  final String userName;
  final String? userAvatar;
  final DateTime joinTime;
  final DateTime? leaveTime;
  final bool isVideoEnabled;
  final bool isAudioEnabled;
  final bool isScreenSharing;
  final int agoraUid;

  CallParticipant({
    required this.userId,
    required this.userName,
    this.userAvatar,
    required this.joinTime,
    this.leaveTime,
    this.isVideoEnabled = true,
    this.isAudioEnabled = true,
    this.isScreenSharing = false,
    required this.agoraUid,
  });

  CallParticipant copyWith({
    String? userId,
    String? userName,
    String? userAvatar,
    DateTime? joinTime,
    DateTime? leaveTime,
    bool? isVideoEnabled,
    bool? isAudioEnabled,
    bool? isScreenSharing,
    int? agoraUid,
  }) {
    return CallParticipant(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userAvatar: userAvatar ?? this.userAvatar,
      joinTime: joinTime ?? this.joinTime,
      leaveTime: leaveTime ?? this.leaveTime,
      isVideoEnabled: isVideoEnabled ?? this.isVideoEnabled,
      isAudioEnabled: isAudioEnabled ?? this.isAudioEnabled,
      isScreenSharing: isScreenSharing ?? this.isScreenSharing,
      agoraUid: agoraUid ?? this.agoraUid,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'userAvatar': userAvatar,
      'joinTime': joinTime.millisecondsSinceEpoch,
      'leaveTime': leaveTime?.millisecondsSinceEpoch,
      'isVideoEnabled': isVideoEnabled,
      'isAudioEnabled': isAudioEnabled,
      'isScreenSharing': isScreenSharing,
      'agoraUid': agoraUid,
    };
  }

  factory CallParticipant.fromMap(Map<String, dynamic> map) {
    return CallParticipant(
      userId: map['userId'],
      userName: map['userName'],
      userAvatar: map['userAvatar'],
      joinTime: DateTime.fromMillisecondsSinceEpoch(map['joinTime']),
      leaveTime: map['leaveTime'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['leaveTime'])
          : null,
      isVideoEnabled: map['isVideoEnabled'] ?? true,
      isAudioEnabled: map['isAudioEnabled'] ?? true,
      isScreenSharing: map['isScreenSharing'] ?? false,
      agoraUid: map['agoraUid'] ?? 0,
    );
  }

  String toJson() => json.encode(toMap());
  factory CallParticipant.fromJson(String source) =>
      CallParticipant.fromMap(json.decode(source));

  // Helper methods
  bool get isOnline => leaveTime == null;
  Duration get callDuration => leaveTime != null
      ? leaveTime!.difference(joinTime)
      : DateTime.now().difference(joinTime);
}

enum CallType { voice, video, group_voice, group_video }

enum CallStatus { initiated, ringing, ongoing, ended, missed, rejected, busy }
