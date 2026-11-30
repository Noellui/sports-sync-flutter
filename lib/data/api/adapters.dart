import '../models/booking.dart';
import '../models/player.dart';
import '../models/sport.dart';
import '../models/turf.dart';
import '../models/turf_image.dart';
import '../models/turf_slot.dart';
import '../models/user.dart';
import '../views.dart';

Map<String, dynamic> object(Object? value) =>
    Map<String, dynamic>.from(value as Map);
List<Map<String, dynamic>> objects(Object? value) =>
    (value as List).map(object).toList();

User apiUser(Map<String, dynamic> row) => User(
  userId: row['user_id'] as String,
  fullName: row['full_name'] as String,
  email: row['email'] as String,
  phoneNumber: row['phone_number'] as String? ?? '',
  passwordHash: '',
  role: UserRole.fromJson(row['role'] as String),
  registrationDate: DateTime.now(),
  accountStatus: UserStatus.fromJson(
    row['account_status'] as String? ?? 'active',
  ),
  profileImage: row['profile_image'] as String?,
);

Player apiPlayer(Map<String, dynamic> row) => Player(
  playerId: row['user_id'] as String,
  userId: row['user_id'] as String,
  preferredSport: row['preferred_sport'] as String?,
  skillLevel: SkillLevel.fromJson(
    row['skill_level'] as String? ?? 'intermediate',
  ),
  city: row['city'] as String? ?? '',
  bio: row['bio'] as String? ?? '',
);

Sport apiSport(Map<String, dynamic> row) {
  final id = row['sport_id'] as String;
  return Sport(
    sportId: id,
    sportName: row['sport_name'] as String,
    description: row['description'] as String? ?? '',
    sportStatus: SportStatus.fromJson(
      row['sport_status'] as String? ?? 'active',
    ),
    imageAsset: 'assets/images/sport_${id == 'pickleball' ? 'tennis' : id}.jpg',
  );
}

int hour(Object? time, int fallback) =>
    time is String ? int.tryParse(time.split(':').first) ?? fallback : fallback;

Turf apiTurf(Map<String, dynamic> row) => Turf(
  turfId: row['turf_id'] as String,
  adminId: row['owner_user_id'] as String? ?? '',
  turfName: row['turf_name'] as String,
  description: row['description'] as String? ?? '',
  openingTime: hour(row['opening_time'], 6),
  closingTime: hour(row['closing_time'], 23),
  turfStatus: TurfStatus.fromJson(row['turf_status'] as String? ?? 'active'),
  address: row['address'] as String? ?? '',
  city: row['city'] as String? ?? '',
  rating: 0,
);

TurfSlot apiSlot(Map<String, dynamic> row) => TurfSlot(
  slotId: row['slot_id'] as String,
  turfId: row['turf_id'] as String,
  sportId: row['sport_id'] as String,
  slotDate: DateTime.parse(row['slot_date'] as String),
  startTime: hour(row['start_time'], 0),
  endTime: hour(row['end_time'], 0),
  price: (row['price_paise'] as num).toDouble() / 100,
  slotStatus: SlotStatus.fromJson(row['slot_status'] as String? ?? 'available'),
);

TurfView apiTurfView(Map<String, dynamic> row, List<Sport> sports) {
  final turf = apiTurf(row);
  final ids = (row['sport_ids'] as List).cast<String>();
  return TurfView(
    turf: turf,
    images: [
      TurfImage(
        imageId: '${turf.turfId}_placeholder',
        turfId: turf.turfId,
        imageUrl: 'assets/images/turf_1.jpg',
        isPrimary: true,
        uploadedAt: DateTime.now(),
      ),
    ],
    sports: sports.where((sport) => ids.contains(sport.sportId)).toList(),
    minPrice: (row['min_price_paise'] as num? ?? 0).toDouble() / 100,
  );
}

Booking apiBooking(Map<String, dynamic> row) {
  final slots = objects(row['slots']);
  return Booking(
    bookingId: row['booking_id'] as String,
    playerId: row['player_user_id'] as String,
    slotId: slots.isEmpty ? '' : slots.first['slot_id'] as String,
    bookingDate: DateTime.parse(row['created_at'] as String),
    bookingAmount: (row['amount_paise'] as num).toDouble() / 100,
    bookingStatus: BookingStatus.fromJson(row['booking_status'] as String),
    cancellationReason: row['cancellation_reason'] as String?,
    playerCount: objects(row['contributions']).length,
    teamId: row['team_id'] as String?,
  );
}
