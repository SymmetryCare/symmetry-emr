import 'package:flutter/material.dart';

/// Amber used wherever a visit waits for the physician's signature.
const Color waitingForSignatureColor = Color(0xFFB45309);

const String waitingForSignatureHelp =
    'This visit waits until the physician signs the order. '
    'It gets a clinician after that.';

/// Stands in for the clinician's photo on a visit held by a Physician Order
/// (task 3.3): it has no clinician until the order is signed.
class WaitingForSignatureIcon extends StatelessWidget {
  const WaitingForSignatureIcon({super.key, required this.radius});

  final double radius;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: waitingForSignatureHelp,
      child: CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFFFFEDD5),
        child: Icon(Icons.hourglass_top,
            size: radius * 1.1, color: waitingForSignatureColor),
      ),
    );
  }
}

/// Visit Details: said in place of the clinician's card.
class WaitingForSignatureNote extends StatelessWidget {
  const WaitingForSignatureNote({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        WaitingForSignatureIcon(radius: 16),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Waiting for signature',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: waitingForSignatureColor)),
              SizedBox(height: 2),
              Text(waitingForSignatureHelp,
                  style: TextStyle(fontSize: 12, color: Color(0xFF666666))),
            ],
          ),
        ),
      ],
    );
  }
}
