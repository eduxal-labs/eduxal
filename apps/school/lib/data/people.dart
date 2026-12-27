// Who counts as someone who runs the school. Owners run it even when nobody added them as staff, so every list, count,
// search and picker of staff includes them. Use these pieces instead of reading `staff` alone.

/// Active owners who have no staff row: a SELECT of their user ids (alias m).
const ownersWithoutStaff = 'SELECT m.user FROM memberships m WHERE m.owner = 1 AND m.status = 1 AND m.user NOT IN (SELECT user FROM staff)';

/// Staff who have not left, as a number to add to: how many owners are not staff yet.
const ownersWithoutStaffCount = 'SELECT count(*) FROM ($ownersWithoutStaff)';
