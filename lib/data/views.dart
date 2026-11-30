import 'models/booking.dart';
import 'models/payment.dart';
import 'models/player.dart';
import 'models/sport.dart';
import 'models/team.dart';
import 'models/team_join_request.dart';
import 'models/team_member.dart';
import 'models/turf.dart';
import 'models/turf_image.dart';
import 'models/turf_slot.dart';
import 'models/user.dart';

/// Turf joined with its images, offered sports and cheapest price.
/// Used by list cards and the detail screen.
class TurfView {
  const TurfView({
    required this.turf,
    required this.images,
    required this.sports,
    required this.minPrice,
  });

  final Turf turf;
  final List<TurfImage> images;
  final List<Sport> sports;

  /// Cheapest currently available price (for "From Rs X / hr").
  final double minPrice;

  String? get primaryImage => images.isNotEmpty ? images.first.imageUrl : null;
}

/// Booking joined with its slot, turf, sport and payment.
class BookingView {
  const BookingView({
    required this.booking,
    this.slot,
    this.turf,
    this.sport,
    this.payment,
    this.contribution,
    this.contributionCount = 0,
    this.paidContributionCount = 0,
    this.hasPendingRefund = false,
    this.player,
    this.playerUser,
    this.slotIds = const [],
    this.canPay = false,
    this.canCancel = true,
  });

  final Booking booking;
  final TurfSlot? slot;
  final Turf? turf;
  final Sport? sport;
  final Payment? payment;
  final BookingContribution? contribution;
  final int contributionCount;
  final int paidContributionCount;
  final bool hasPendingRefund;

  /// The player who made the booking (for admin views).
  final Player? player;
  final User? playerUser;
  final List<String> slotIds;
  final bool canPay;
  final bool canCancel;

  DateTime? get slotStart {
    final value = slot;
    if (value == null) return null;
    return DateTime(
      value.slotDate.year,
      value.slotDate.month,
      value.slotDate.day,
      value.startTime,
    );
  }

  String? get slotRange => slot?.rangeLabel;

  bool get isUpcoming =>
      booking.bookingStatus == BookingStatus.confirmed &&
      (slotStart == null || slotStart!.isAfter(DateTime.now()));
}

/// The signed-in player's share of a booking, including unpaid and refund states.
class BookingContribution {
  const BookingContribution({required this.amount, required this.status});

  final double amount;
  final String status;

  String get statusLabel => switch (status) {
    'paid' => 'Paid',
    'unpaid' => 'Unpaid',
    'refund_due' => 'Refund due',
    'refunded' => 'Refunded',
    _ => 'Unknown',
  };
}

/// Team joined with its sport, members and pending requests.
class TeamView {
  const TeamView({
    required this.team,
    required this.sport,
    required this.members,
    required this.memberUsers,
    this.captain,
    this.pendingRequests = const [],
    this.requesterUsers = const {},
  });

  final Team team;
  final Sport sport;
  final List<TeamMember> members;

  /// Users corresponding to [members] (same order).
  final List<User> memberUsers;
  final User? captain;

  /// Pending join requests (captain view).
  final List<TeamJoinRequest> pendingRequests;

  /// playerId -> requesting User for [pendingRequests].
  final Map<String, User> requesterUsers;

  int get memberCount => members
      .where((m) => m.membershipStatus == MembershipStatus.active)
      .length;

  /// 0.0–1.0 fill ratio for the progress bar.
  double get fillRatio => team.requiredPlayers == 0
      ? 0
      : (memberCount / team.requiredPlayers).clamp(0.0, 1.0);
}
