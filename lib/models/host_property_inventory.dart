typedef Json = Map<String, dynamic>;

class HostPropertyInventory {
  final String propertyId;
  final String propertyName;
  final int unitsCount;
  final List<HostMilestone> milestones;
  final List<HostUnitSummary> units;

  HostPropertyInventory._(this.propertyId, this.propertyName, this.unitsCount,
      this.milestones, this.units);

  factory HostPropertyInventory.fromJson(Json json, String expectedId) {
    final stages = json['milestones'];
    final count = json['unitsCount'];
    if (json['propertyId'] != expectedId ||
        expectedId.isEmpty ||
        json['propertyName'] is! String ||
        stages is! Json ||
        count is! int ||
        count < 0) {
      throw const FormatException('Invalid property inventory');
    }
    final milestones = <HostMilestone>[];
    for (var step = 1; step <= 3; step++) {
      final stage = stages['step$step'];
      if (stage is! Json ||
          stage['isCompleted'] is! bool ||
          stage['title'] is! String) {
        throw const FormatException('Invalid property milestone');
      }
      milestones.add(HostMilestone(stage['title'], stage['isCompleted']));
    }
    final cards = stages['step2']['units'];
    if (cards is! List || cards.length != count) {
      throw const FormatException('Incomplete unit inventory');
    }
    final ids = <String>{};
    final units = <HostUnitSummary>[];
    for (final card in cards) {
      if (card is! Json ||
          card['unitId'] is! String ||
          (card['unitId'] as String).trim().isEmpty ||
          !ids.add(card['unitId'])) {
        throw const FormatException('Invalid unit identifier');
      }
      units.add(HostUnitSummary(card));
    }
    return HostPropertyInventory._(
        expectedId, json['propertyName'], count, milestones, units);
  }
}

class HostMilestone {
  final String title;
  final bool completed;
  const HostMilestone(this.title, this.completed);
}

class HostUnitSummary {
  final Json fields;
  HostUnitSummary(Json fields) : fields = Map.unmodifiable(fields);
  String get id => fields['unitId'];
  String get name => fields['unitName'] ?? fields['roomName'] ?? id;
  String? get purpose => fields['listingPurpose'];
  Iterable<String> get details sync* {
    for (final value in [
      purpose,
      fields['guestsFormatted'] ??
          (fields['guests'] == null ? null : 'Guests: ${fields['guests']}'),
      fields['formattedPrice'] ?? fields['price'],
      fields['bedFormatted'] ??
          (fields['bedsCount'] == null ? null : 'Beds: ${fields['bedsCount']}'),
      fields['bathroomFormatted'] ?? fields['bathroomType'],
      fields['noOfUnitsFormatted'] ??
          fields['roomsCountFormatted'] ??
          fields['roomsCount'],
      fields['eventFormatted'] ?? fields['event'],
      fields['typeOfVenueFormatted'] ?? fields['typeOfVenue'],
    ]) {
      if (value != null) yield value.toString();
    }
  }
}

class HostReferenceOption {
  final String key;
  final String label;
  const HostReferenceOption(this.key, this.label);
}

class HostEventCategory extends HostReferenceOption {
  final List<String> events;
  HostEventCategory(Json json)
      : events = List<String>.from(json['events']),
        super(json['key'], json['name']);
}

class HostEventMetadata {
  final Json _fields;
  HostEventMetadata(this._fields);
  List<HostEventCategory>? get categories => (_fields['categories'] as List?)
      ?.map((e) => HostEventCategory(e))
      .toList();
  List<String>? get hallTypes =>
      (_fields['hallTypes'] as List?)?.cast<String>();
  List<String>? get venueViews =>
      (_fields['venueViews'] as List?)?.cast<String>();
  List<String>? get eventSpaces =>
      (_fields['eventSpaces'] as List?)?.cast<String>();
  List<String>? get seatingArrangements =>
      (_fields['seatingArrangements'] as List?)?.cast<String>();
  List<String>? get photographyAreas =>
      (_fields['photographyAreas'] as List?)?.cast<String>();
  List<String>? get cuisines => (_fields['cuisines'] as List?)?.cast<String>();
  List<String>? get equipmentAmenities =>
      (_fields['equipmentAmenities'] as List?)?.cast<String>();
  List<String>? get cookingFacilities =>
      (_fields['cookingFacilities'] as List?)?.cast<String>();
  List<String>? get alcoholAreas =>
      (_fields['alcoholAreas'] as List?)?.cast<String>();
  List<String>? get functionRoomAmenities =>
      (_fields['functionRoomAmenities'] as List?)?.cast<String>();
}

class HostStep3Metadata {
  final Json _fields;
  HostStep3Metadata(this._fields);
  List<HostReferenceOption>? _options(String field, String label) =>
      (_fields[field] as List?)
          ?.map((e) => HostReferenceOption(e['key'], e[label]))
          .toList();
  List<HostReferenceOption>? get ownershipTypes =>
      _options('ownershipTypes', 'label');
  List<HostReferenceOption>? get guestPaymentOptions =>
      _options('guestPaymentOptions', 'title');
  List<HostReferenceOption>? get launchModes =>
      _options('launchModes', 'title');
  List<String>? get businessTypes =>
      (_fields['businessTypes'] as List?)?.cast<String>();
  List<String>? get representativeDesignations =>
      (_fields['representativeDesignations'] as List?)?.cast<String>();
}

class HostReferenceMetadata {
  final HostEventMetadata? eventMetadata;
  final HostStep3Metadata? step3Metadata;
  HostReferenceMetadata.fromJson(Json json)
      : eventMetadata = json['eventMetadata'] == null
            ? null
            : HostEventMetadata(json['eventMetadata']),
        step3Metadata = json['step3Metadata'] == null
            ? null
            : HostStep3Metadata(json['step3Metadata']);
}
