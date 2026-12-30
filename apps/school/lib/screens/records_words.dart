// The usual answers of the facilities forms, so a person picks a word instead of typing one: units, kinds, reasons, dishes and so on. A form
// offers the words already used in this school first and "Other" to add the school's own; a value that is not in a list stays valid and shown.

import '../data/db.dart';
import 'records_data.dart';

/// Units of stock.
const stockUnits = ['piece', 'kg', 'g', 'litre', 'ml', 'packet', 'box', 'bag', 'crate', 'carton', 'dozen', 'bottle', 'tin', 'roll', 'ream', 'bale', 'set', 'pair'];

/// Names of things kept, by the kind of store (kindGeneral ... kindBoarding): suggestions, never a limit.
const itemNamesByKind = <int, List<String>>{
  kindGeneral: ['Chalk', 'Dusters', 'Exercise books', 'Pens', 'Pencils', 'Printing paper', 'Markers', 'Brooms', 'Soap', 'Toilet paper', 'Light bulbs', 'Batteries', 'Envelopes', 'Stapler pins'],
  kindKitchen: ['Maize flour', 'Rice', 'Beans', 'Maize', 'Cooking oil', 'Sugar', 'Salt', 'Tea leaves', 'Milk', 'Wheat flour', 'Cabbage', 'Kale', 'Tomatoes', 'Onions', 'Potatoes', 'Meat', 'Fish', 'Eggs', 'Firewood', 'Gas'],
  kindLibrary: ['Book covers', 'Labels', 'Stamp pads', 'Date stamps', 'Cards'],
  kindLab: ['Beaker', 'Test tubes', 'Conical flask', 'Bunsen burner', 'Thermometer', 'Litmus paper', 'Hydrochloric acid', 'Sulphuric acid', 'Sodium hydroxide', 'Copper sulphate', 'Magnesium ribbon', 'Wires', 'Bulbs', 'Batteries', 'Slides', 'Gloves', 'Goggles'],
  kindDispensary: ['Paracetamol', 'Amoxicillin', 'ORS sachets', 'Cotton wool', 'Bandages', 'Plasters', 'Antiseptic', 'Gloves', 'Thermometer', 'Malaria tests', 'Ibuprofen', 'Zinc tablets', 'Antihistamine'],
  kindBoarding: ['Mattresses', 'Blankets', 'Bed sheets', 'Pillows', 'Buckets', 'Mosquito nets', 'Bed frames', 'Lockers'],
};

/// Names of stores, by kind.
const storeNamesByKind = <int, List<String>>{
  kindGeneral: ['Main store', 'Stationery store', 'Sports store', 'Cleaning store'],
  kindKitchen: ['Main kitchen', 'Dry food store', 'Cold room', 'Gas and firewood'],
  kindLibrary: ['Library store'],
  kindLab: ['Chemistry store', 'Physics store', 'Biology store', 'Computer lab store'],
  kindDispensary: ['Dispensary', 'First-aid room'],
  kindBoarding: ['Boarding store', 'Linen store'],
};

/// Hazards of what a store keeps.
const hazardWords = ['Flammable', 'Corrosive', 'Toxic', 'Irritant', 'Oxidising', 'Harmful', 'Keep cold', 'Keep dry', 'Keep away from light', 'Wear gloves', 'Wear goggles'];

const receiveReasons = ['Bought', 'Donated', 'Delivered', 'Transferred in', 'Opening stock'];
const takeReasons = ['Lesson', 'Cooking', 'Cleaning', 'Office use', 'Sports', 'Repairs', 'Given to a class', 'Broken', 'Spilled', 'Spoiled', 'Lost', 'Past its date'];
const fixReasons = ['Count difference', 'Wrong entry', 'Found', 'Spoiled', 'Damaged'];

/// Reasons for changing a quantity upwards and downwards ("Edit quantity"): what each does is in [QuantityWay].
const moreReasons = ['Bought', 'Donated', 'Returned', 'Opening stock', 'Found', 'Count difference'];
const lessReasons = ['Used', 'Issued', 'Damaged', 'Lost', 'Past its date', 'Count difference'];

/// Kinds of equipment.
const equipmentKinds = ['Furniture', 'Laboratory', 'Sports', 'Computers', 'Audio-visual', 'Kitchen', 'Tools', 'Vehicles', 'Cleaning', 'Music', 'Boarding'];

/// Where equipment is kept, besides the places already used.
const equipmentPlaces = ['Store room', 'Staff room', 'Library', 'Computer lab', 'Chemistry lab', 'Physics lab', 'Biology lab', 'Kitchen', 'Dining hall', 'Hall', 'Office', 'Playground'];

const serviceWork = ['Serviced', 'Cleaned', 'Repaired', 'Replaced a part', 'Calibrated', 'Inspected', 'Painted', 'Tested'];
const statusReasons = ['Broken', 'Stolen', 'Worn out', 'Out of date', 'Missing', 'Beyond repair', 'Sold'];

const dishWords = ['Ugali and sukuma wiki', 'Rice and beans', 'Githeri', 'Chapati and beans', 'Porridge', 'Tea and bread', 'Ugali and fish', 'Pilau', 'Rice and stew', 'Mandazi', 'Boiled eggs', 'Fruit', 'Ugali and meat', 'Rice and cabbage'];
const labNames = ['Physics lab', 'Chemistry lab', 'Biology lab', 'Computer lab', 'Home science room', 'Workshop'];
const leaveReasons = ['Medical', 'Family emergency', 'Funeral', 'School fees', 'Exeat', 'Sports trip', 'School trip', 'Home for the weekend', 'Appointment'];

/// Words already used in a column of a table, for a form to offer first.
List<String> used(Db db, String table, String column) => [
  for (final r in db.select("SELECT DISTINCT $column AS w FROM $table WHERE $column IS NOT NULL AND $column != '' ORDER BY $column")) r['w'] as String,
];

/// Places already used: of equipment, labs and the places of what is kept.
List<String> usedPlaces(Db db) => {...used(db, 'assets', 'place'), ...used(db, 'labs', 'place')}.toList()..sort();

const complaintWords = ['Headache', 'Fever', 'Stomach ache', 'Cough', 'Cold', 'Sore throat', 'Toothache', 'Injury', 'Cut or wound', 'Vomiting', 'Diarrhoea', 'Rash', 'Eye problem', 'Earache', 'Dizziness', 'Asthma', 'Period pain', 'Feeling weak', 'Malaria symptoms'];
const doseWords = ['1 tablet', '2 tablets', 'Half a tablet', '1 capsule', '5 ml', '10 ml', '1 sachet', '1 application', 'As directed'];
const restockReasons = ['The term is starting', 'Running low', 'Expired', 'More students are sick', 'Out of stock'];
const incidentPlaces = ['Classroom', 'Dormitory', 'Playground', 'Dining hall', 'Toilets', 'Laboratory', 'Library', 'Gate', 'School bus', 'Sports field', 'Staff room'];
const damageItems = ['Window pane', 'Desk', 'Chair', 'Textbook', 'Library book', 'Door', 'Lab equipment', 'Bed', 'Mattress', 'Uniform', 'Computer', 'Tap'];
const waiverReasons = ['Paid by someone else', 'Accident', 'Not the student\'s fault', 'Hardship', 'Entered by mistake', 'Agreed with the family'];

const jobTitles = ['Teacher', 'Head teacher', 'Deputy head teacher', 'Head of department', 'Bursar', 'Accountant', 'Secretary', 'Nurse', 'Cook', 'Librarian', 'Storekeeper', 'Laboratory technician', 'Matron', 'Boarding master', 'Counsellor', 'Driver', 'Watchman', 'Cleaner', 'Groundsman'];
