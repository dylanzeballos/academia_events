import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/date_formatter.dart';
import '../core/utils/department_order.dart';
import '../data/models/event_filter_state.dart';
import '../data/models/event_model.dart';
import '../data/repositories/events_repository.dart';
import '../data/services/events_service.dart';
import '../data/services/locations_service.dart';
import 'organization_provider.dart';
import 'public_events_provider.dart' show eventFiltersProvider;


// ─── SERVICES PROVIDERS ───
part 'events_provider_p1.dart';
