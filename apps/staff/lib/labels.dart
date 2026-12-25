// The meaning of every status number the API returns (mirrors dashboard/src/format.ts).

import 'package:eduxal_core/eduxal_core.dart';

const schoolStatus = <int, Label>{0: ('Trial', Tone.info), 1: ('Active', Tone.ok), 2: ('Suspended', Tone.bad), 3: ('Closed', Tone.off)};
const schoolKind = <int, String>{0: 'School', 1: 'Eduxal online school'};
const userStatus = <int, Label>{
  0: ('Invited', Tone.info),
  1: ('Pending', Tone.wait),
  2: ('Active', Tone.ok),
  3: ('Suspended', Tone.bad),
  4: ('Deleting', Tone.off),
};
const memberStatus = <int, Label>{
  0: ('Invited', Tone.info),
  1: ('Active', Tone.ok),
  2: ('Declined', Tone.off),
  3: ('Revoked', Tone.off),
  4: ('Left', Tone.off),
};
const staffStatus = <int, Label>{0: ('Trial', Tone.info), 1: ('Active', Tone.ok), 2: ('Paused', Tone.wait), 3: ('Left', Tone.off)};
const suspensionStatus = <int, Label>{0: ('Active', Tone.bad), 1: ('Disputed', Tone.wait), 2: ('In review', Tone.info), 3: ('Lifted', Tone.off)};
const lessonStatus = <int, Label>{0: ('Draft', Tone.off), 1: ('In review', Tone.wait), 2: ('Approved', Tone.ok), 3: ('Retired', Tone.off)};
const testimonialStatus = <int, Label>{0: ('Submitted', Tone.wait), 1: ('Approved', Tone.ok), 2: ('Rejected', Tone.bad), 3: ('Hidden', Tone.off)};
const ticketStatus = <int, Label>{0: ('Open', Tone.wait), 1: ('Waiting on user', Tone.info), 2: ('Resolved', Tone.ok), 3: ('Closed', Tone.off)};
const ticketKind = <int, Label>{
  0: ('Account recovery', Tone.info),
  1: ('Billing', Tone.wait),
  2: ('Bug', Tone.bad),
  3: ('Question', Tone.off),
  4: ('Complaint', Tone.bad),
};
const channelName = <int, String>{0: 'App', 1: 'WhatsApp', 2: 'Email'};
const employmentKind = <int, String>{0: 'Hired', 1: 'Let go', 2: 'Quit'};
const platformName = <int, String>{0: 'Android', 1: 'iPhone', 2: 'Web', 3: 'Windows'};
const residencyName = <int, String>{0: 'Default', 1: 'European Union', 2: 'United States'};

/// relations scope names (catalogue.Scope).
const scopeName = <int, String>{0: 'Curriculum', 1: 'Grade', 2: 'Subject', 3: 'Department', 5: 'Platform', 6: 'Topic', 7: 'Lesson', 8: 'Question'};
const platformId = '000000000000000000000000';

// Billing
const planStatus = <int, Label>{0: ('Active', Tone.ok), 1: ('Retired', Tone.off)};
const subscriptionStatus = <int, Label>{0: ('Trial', Tone.info), 1: ('Active', Tone.ok), 2: ('Past due', Tone.bad), 3: ('Cancelled', Tone.off)};
const invoiceStatus = <int, Label>{0: ('Draft', Tone.off), 1: ('Issued', Tone.info), 2: ('Paid', Tone.ok), 3: ('Overdue', Tone.bad), 4: ('Void', Tone.off)};
const itemKind = <int, String>{0: 'Seats', 1: 'Extra seats', 2: 'Adjustment'};
const paymentMethod = <int, String>{0: 'M-Pesa STK push', 1: 'M-Pesa paybill', 2: 'Bank transfer', 3: 'Card'};
const paymentStatus = <int, Label>{0: ('Pending', Tone.wait), 1: ('Completed', Tone.ok), 2: ('Failed', Tone.bad), 3: ('Refunded', Tone.off)};
const unitName = <int, String>{0: 'learner', 1: 'school'};

// Hiring
const openingStatus = <int, Label>{0: ('Draft', Tone.off), 1: ('Open', Tone.ok), 2: ('Paused', Tone.wait), 3: ('Closed', Tone.off)};
const stageStatus = <int, Label>{
  0: ('Applied', Tone.info),
  1: ('Screened', Tone.info),
  2: ('Interview', Tone.wait),
  3: ('Offered', Tone.wait),
  4: ('Hired', Tone.ok),
  5: ('Rejected', Tone.bad),
  6: ('Withdrawn', Tone.off),
};
const interviewKind = <int, String>{0: 'Screening call', 1: 'Subject interview', 2: 'Demo lesson', 3: 'Panel interview'};
const interviewStatus = <int, Label>{0: ('Scheduled', Tone.info), 1: ('Held', Tone.ok), 2: ('No-show', Tone.bad), 3: ('Cancelled', Tone.off)};
const verdictName = <int, Label>{0: ('Strong no', Tone.bad), 1: ('No', Tone.bad), 2: ('Yes', Tone.ok), 3: ('Strong yes', Tone.ok)};
const offerStatus = <int, Label>{
  0: ('Draft', Tone.off),
  1: ('Sent', Tone.wait),
  2: ('Accepted', Tone.ok),
  3: ('Declined', Tone.bad),
  4: ('Withdrawn', Tone.off),
};
const payUnit = <int, String>{0: 'month', 1: 'hour', 2: 'reviewed item'};

const channelStatus = <int, Label>{0: ('Pending', Tone.wait), 1: ('Verified', Tone.info), 2: ('Active', Tone.ok), 3: ('Disabled', Tone.off)};
const channelKind = {0: 'Paybill', 1: 'Till'};
