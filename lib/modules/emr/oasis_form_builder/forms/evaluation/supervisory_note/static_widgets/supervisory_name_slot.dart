// Where Question761146002 puts the Name box (pure, so it is tested on the VM).

/// Where the Name box starts and how wide it is, as fractions of the card
/// (the Figma, on a wide card).
const _nameStart = 0.72;
const _nameWidth = 0.26;

/// The options start at 4/9 of the card (StaticRadioWidget's 4:5 split);
/// "( ) LVN  ( ) HHA" needs about this much after that.
const _optionsReserve = 340.0;

/// Narrower than this (e.g. with the Comments panel open) the Name box goes on
/// its own line under the first row instead.
const _nameMinWidth = 200.0;

/// The Name box beside "Supervisory visit for:": its left edge and width in a
/// card [width] wide, or null when it does not fit clear of LVN / HHA.
({double left, double width})? supervisoryNameSlot(double width) {
  final optionsEnd = width * 4 / 9 + _optionsReserve;
  final left = width * _nameStart > optionsEnd ? width * _nameStart : optionsEnd;
  final room = width * 0.98 - left;
  if (room < _nameMinWidth) return null;
  return (left: left, width: room < width * _nameWidth ? room : width * _nameWidth);
}
