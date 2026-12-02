import 'host_property_inventory.dart';

/// Converts the event wizard selections into the documented event-create body.
class HostEventUnitDraft {
  final String propertyId;
  final Json selections;
  const HostEventUnitDraft(this.propertyId, this.selections);

  Json toRequest() {
    final d = selections;
    if (propertyId.isEmpty ||
        d['unitName'] is! String ||
        d['eventPricing'] is! Map) {
      throw const FormatException(
          'Save the property and complete event pricing first.');
    }
    Map group(String key) => d[key] as Map? ?? const {};
    num? number(dynamic value) => num.tryParse(
        '${value ?? ''}'.replaceAll(',', '').replaceAll(' ft', '').trim());
    Json policy(String key, String field) =>
        {field: group(key)['option'], 'conditions': group(key)['conditions']};
    final quote = group('eventPricing');
    final dimensions = group('hallDimensions');
    final slots = group('timeSlots');
    final refund = group('nonRefundablePlan');
    final alcohol = group('alcoholPolicy');
    final cancellation = group('cancellationPolicy');
    final outdoor = group('outdoorFeatures');
    const outdoorKeys = {
      'airConditioned': 'hasAirCondition',
      'attachedGarden': 'hasOutdoorGardenLawn',
      'musicAllowedOutside': 'isMusicAllowedOutside',
      'tentAllowed': 'canTentShamyanaErected',
      'outdoorLighting': 'hasOutdoorLighting',
      'outdoorSeatingSetup': 'canChairsTablesSetupOutside',
      'outdoorCateringAllowed': 'isOutdoorCateringPermitted',
      'usableInRainySeason': 'isGardenUsableRainySeason'
    };
    final kitchen = group('kitchen'),
        toilets = group('washrooms'),
        parking = group('parking');
    final building = group('building'), generator = group('generator');
    return {
      'propertyId': propertyId,
      'listingPurpose': 'event',
      'banquetHallType': d['venueType'],
      'unitName': d['unitName'],
      'hallsCount': d['hallCount'],
      'bookingAcceptance':
          d['bookingMode'].toString().toLowerCase().contains('instant')
              ? 'instant'
              : 'review_request',
      'eventsOffered': d['eventsOffered'],
      'selectedEventSummary': [
        for (final e in group('eventCategories').entries)
          {
            'category': e.key,
            'status': (e.value as List).isEmpty
                ? 'Not Accepted'
                : '${e.value.length} out of ${group('eventCategoryTotals')[e.key]} events'
          }
      ],
      'venueDetails': {
        'venueViews': d['views'],
        'eventSpaces': d['expectedSpaces'],
        'indoorOutdoor': (d['indoorOutdoor'] as List? ?? []).join(' + '),
        'seatingArrangements': d['seatingOptions'],
        'hallDimensions': {
          for (final key in ['length', 'width', 'ceilingHeight'])
            if (number(dimensions[key]) != null)
              key: number(dimensions[key]),
          'unit': 'Feet'
        },
        'floatingCapacity': number(d['hallCapacity']),
        'seatingCapacity': number(d['seatingCapacity'])
      },
      'stageDetails': {
        'hasStage': (d['stageLocations'] as List? ?? []).isNotEmpty,
        'location': (d['stageLocations'] as List? ?? []).join(', '),
        ...group('stageDimensions')
      },
      'diningDetails': {
        'isDiningCovered': d['diningCoveredInHall'],
        'location': (d['diningLocations'] as List? ?? []).join(', '),
        ...group('diningDimensions'),
        'diningCapacity': number(d['diningCapacity'])
      },
      'functionRooms': {
        for (final k in ['bridalRoom', 'groomRoom', 'vipRoom', 'changingRooms'])
          (k == 'vipRoom' ? 'vipGreenRoom' : k): {
            'available': group(k)['hasRoom'],
            'amenities': group(k)['amenities'],
            if (k == 'changingRooms' && number(group(k)['count']) != null)
              'count': number(group(k)['count'])
          }
      },
      if (d['guestAccommodation'] != null)
        'guestAccommodation': d['guestAccommodation'],
      'outdoorEnvironment': {
        for (final e in outdoorKeys.entries)
          if (outdoor.containsKey(e.key)) e.value: outdoor[e.key]
      },
      'infrastructure': {
        if (d['lawnSize'] != null) 'lawnSize': d['lawnSize'],
        'kitchen': {
          'hasKitchen': kitchen['available'],
          'cateringPermission': kitchen['whoCanUse'],
          'cookingFacilities': kitchen['cookingFacilities']
        },
        'toilets': {
          'separateMenWomen': toilets['separateMenWomen'],
          'disabledAccessible': toilets['accessible'],
          'locatedInsideVenue': toilets['insideVenue']
        },
        'parking': {
          'type': parking['availability'] == 'Yes, free'
              ? 'free'
              : parking['availability'] == 'Yes, paid'
                  ? 'paid'
                  : 'no',
          'carCapacity': parking['carCapacity'],
          'isPavedConcrete': parking['paved'],
          'separateBikeParking': parking['bikeArea'],
          'hasValetParking': parking['valet']
        },
        'liftAndAccessibility': {
          'hasLift': building['lift'],
          'groundFloorOnly': building['groundFloor'],
          'hasBackupStaircase': building['stairsBackupIfLiftFails']
        },
        'powerBackup': {
          'hasGenerator': generator['available'],
          'covers': generator['covers']
        }
      },
      'photographyAreas': d['photographyAreas'],
      'cuisinesAllowed': [d['cuisine']],
      'equipmentAmenities': d['unitFacilities'],
      'timeSlots': [
        for (final i in [1, 2])
          if ((slots['slot$i'] ?? '') != '' ||
              (i == 1 && slots['twentyFourHours'] == true))
            {
              'slotName': 'Slot $i',
              'timeWindow': slots['slot$i'],
              if (slots['twentyFourHours'] == true) 'duration': '24 Hours'
            }
      ],
      'eventPricing': {
        'eventHallRent': number(d['basePrice']),
        'netEarnings': quote['netEarnings'],
        'perPlateVeg': number(d['vegPlatePrice']) ?? 0,
        'perPlateNonVeg': number(d['nonVegPlatePrice']) ?? 0,
        'commissionPercent': quote['commissionPercent'],
        'couponCode': d['couponCode'],
        'couponDiscount': quote['couponDiscount']
      },
      'standardRatePlans': [
        for (final p in d['ratePlans'] as List)
          {'eventCombo': p['name'], 'guestPay': number(p['guestKeyPrice'])}
      ],
      'decorationPolicy': policy('decorationPolicy', 'policyType'),
      'cateringPolicy': policy('cateringPolicy', 'policyType'),
      'djMusicPolicy': policy('djPolicy', 'providerType'),
      'alcoholPolicy': {
        'permitted': alcohol['permitted'],
        'arrangers': [
          if ((alcohol['whoCanArrange'] ?? '') != '') alcohol['whoCanArrange']
        ],
        'consumptionAreas': alcohol['consumedAt'],
        'conditions': alcohol['conditions']
      },
      'cancellationPolicyEvent': {
        'noCancellationByGuests':
            cancellation['option'] == 'No cancellation by guests',
        'cancelWithin24hFeeWindows':
            cancellation['option']?.toString().contains('24 hours') ?? false,
        'conditions': cancellation['conditions']
      },
      'paymentRefundPolicy': {
        'advanceCannotBeRefunded':
            refund['option'] == 'Advance amount cannot be refundable',
        'advanceRefundedWithCancellationFee': refund['option'] ==
            'Advance amount can be refunded with cancellation fee',
        'conditions': [refund['conditions'], d['paymentRefundConditions']]
            .whereType<String>()
            .where((v) => v.isNotEmpty)
            .join('\n')
      },
      'propertyRules': d['propertyRules'],
      'safetySecurity': d['safetySecurity'],
      'photos': d['photos'],
    };
  }
}
