// Words for what the school refuses when comments and the school's own questions are sent (never the code itself).

/// The words for what the school may refuse (never the code itself).
const commentReasonsWords = {
  'enough_today': 'You have sent as many comments as you may today (20). Try again tomorrow.',
  'too_many_open': 'You have 50 comments that System has not answered yet. Wait for answers before sending more.',
  'school_enough_today': 'Your school has sent as many comments as it may today. Try again tomorrow.',
  'already_sent': 'A comment about this was already sent.',
  'reason_invalid': 'Pick what the comment is about.',
  'body_required': 'Write your comment.',
  'body_too_long': 'The comment is longer than 1,000 characters.',
  'part_too_long': 'The part is too long.',
  'lesson_not_found': 'This lesson is not at the school any more.',
  'item_invalid': 'This lesson or question cannot be commented on.',
};

/// Words for the server's refusals of own question actions.
const ownReasons = {
  'in_use': 'This question was already used on a paper, homework or assessment, so it cannot be deleted. Archive it instead.',
  'archived': 'This question is archived. Restore it first.',
  'body_invalid': 'The question could not be read. Check it and save again.',
  'body_too_long': 'The question is too long. Shorten the text.',
  'invalid_content': 'The question is not complete.',
  'too_many': 'The school has as many questions as it may keep.',
  'version_exists': 'This version was already saved.',
  'kind_invalid': 'Pick one of the kinds of question.',
};

