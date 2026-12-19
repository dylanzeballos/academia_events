import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../data/models/organization_model.dart';
import '../data/models/organization_member_model.dart';
import '../data/models/organization_invitation_model.dart';
import '../data/models/organization_image_model.dart';
import '../data/repositories/organization_repository.dart';
import '../data/services/organization_service.dart';
import 'auth_provider.dart';
import 'layout_mode_provider.dart';


part 'organization_provider_p1.dart';
part 'organization_provider_p2.dart';
