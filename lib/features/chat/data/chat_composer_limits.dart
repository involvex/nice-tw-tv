/// Twitch chat messages are capped at 500 characters.
const kChatMaxLength = 500;

/// Remaining-count appears once the draft is longer than this.
const kChatCounterVisibleAfter = 400;

String clampChatMessage(String text, {int maxLength = kChatMaxLength}) {
  if (text.length <= maxLength) return text;
  return text.substring(0, maxLength);
}

bool chatCounterVisible(int length) => length > kChatCounterVisibleAfter;

int chatCharsRemaining(int length, {int maxLength = kChatMaxLength}) {
  return (maxLength - length).clamp(0, maxLength);
}
