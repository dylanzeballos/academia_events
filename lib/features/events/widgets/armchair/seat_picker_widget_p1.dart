part of 'seat_picker_widget.dart';

class SeatPickerWidget extends StatefulWidget {
  final List<SeatModel> seats;
  final VenueLayout layout;
  final List<SeatModel> selectedSeats;
  final ValueChanged<SeatModel> onSeatToggle;
  final VoidCallback? onConfirmPurchase;
  final Duration? timeLeft;
  final String eventTitle;
  final String eventDate;
  final String eventTime;
  final String cityName;

  const SeatPickerWidget({
    super.key,
    required this.seats,
    this.layout = const VenueLayout(),
    required this.selectedSeats,
    required this.onSeatToggle,
    this.onConfirmPurchase,
    this.timeLeft,
    this.eventTitle = 'Evento',
    this.eventDate = 'Fecha del evento',
    this.eventTime = 'Horario',
    this.cityName = 'Cochabamba',
  });

  @override
  State<SeatPickerWidget> createState() => _SeatPickerWidgetState();
}
