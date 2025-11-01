enum MentionType { direct, channel, group, reply, thread, announcement, system }

enum MentionContext {
  message,
  poll,
  document,
  post,
  comment,
  task,
  announcement,
  meeting,
}

enum MentionAction {
  reply,
  react,
  pin,
  like,
  share,
  delete,
  markRead,
  markUnread,
}

enum MentionStatus { active, muted, archived, deleted, resolved }
