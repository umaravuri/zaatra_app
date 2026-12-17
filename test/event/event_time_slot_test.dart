import 'package:flutter_test/flutter_test.dart';
import 'package:zaatra_app/models/event_models.dart';

void main() {
  group('EventTimeSlot.normalizeSlotType', () {
    test('preserves valid backend enum values', () {
      for (final valid in ['morning', 'afternoon', 'custom', 'full_day']) {
        expect(EventTimeSlot.normalizeSlotType(valid), valid);
        expect(EventTimeSlot.normalizeSlotType(valid.toUpperCase()), valid);
      }
    });

    test('maps Slot 1 and Slot 2 to morning and afternoon', () {
      final slot1 = EventTimeSlot.fromJson({
        'slotIndex': 1,
        'slotName': 'Slot 1',
        'startTime': '06:00 AM',
        'endTime': '02:00 PM',
      });
      final slot2 = EventTimeSlot.fromJson({
        'slotIndex': 2,
        'slotName': 'Slot 2',
        'startTime': '04:00 PM',
        'endTime': '12:00 PM',
      });

      expect(slot1.slotType, 'morning');
      expect(slot2.slotType, 'afternoon');
    });

    test('maps evening and all-day variants', () {
      expect(
        EventTimeSlot.normalizeSlotType('evening'),
        'afternoon',
      );
      expect(
        EventTimeSlot.normalizeSlotType('All Day'),
        'full_day',
      );
    });
  });
}
