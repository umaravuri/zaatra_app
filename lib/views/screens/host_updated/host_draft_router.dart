import 'package:flutter/material.dart';
import '../../../models/host_updated_property_draft_model.dart';
import 'host_screen_5_property_type.dart';
import 'host_screen_6_property_count.dart';
import 'host_screen_8_location_map.dart';
import 'host_screen_9_channel_manager.dart';
import 'host_screen_10_property_name_rating.dart';
import 'host_screen_11_facilities.dart';
import 'host_screen_12_facility_pricing.dart';
import 'host_screen_13_breakfast_rules_languages.dart';
import 'host_screen_14_pet_policy.dart';
import 'host_screen_15_property_hub.dart';
import 'host_screen_19_post_unit_hub.dart';

/// Maps a server-returned property draft to the exact onboarding milestone screen.
Widget screenForResumedDraft(
  HostUpdatedPropertyDraft draft,
  Map<String, dynamic> rawDraft,
) {
  final step1Done = rawDraft['step1Completed'] == true;
  final step2Done = rawDraft['step2Completed'] == true;
  final step3Done = rawDraft['step3Completed'] == true;

  if (step2Done && !step3Done) {
    return HostScreen19PostUnitHub(draft: draft);
  }
  if (step1Done && !step2Done) {
    return HostScreen15PropertyHub(draft: draft);
  }

  final step = int.tryParse(
        (rawDraft['onboardingStep'] ?? rawDraft['step'] ?? 1).toString(),
      ) ??
      1;

  if (step >= 14) return HostScreen15PropertyHub(draft: draft);
  if (step >= 11) return HostScreen14PetPolicy(draft: draft);
  if (step >= 10) return HostScreen13BreakfastRulesLanguages(draft: draft);
  if (step >= 9) return HostScreen12FacilityPricing(draft: draft);
  if (step >= 8) return HostScreen11Facilities(draft: draft);
  if (step >= 7) return HostScreen10PropertyNameRating(draft: draft);
  if (step >= 6) return HostScreen9ChannelManager(draft: draft);
  if (step >= 5) return HostScreen8LocationMap(draft: draft);
  if (step >= 2) return HostScreen6PropertyCount(draft: draft);
  return HostScreen5PropertyType(draft: draft);
}
