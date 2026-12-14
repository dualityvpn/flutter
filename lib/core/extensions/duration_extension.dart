extension DurationExtension on Duration {
  String get hms {
    final String secondsString = inSeconds.remainder(60).abs().toString().padLeft(2, "0");
    final String minutesString = inMinutes.remainder(60).abs().toString().padLeft(2, "0");
    final String hoursString = inHours.abs().toString().padLeft(2, "0");
    return [hoursString, minutesString, secondsString].join(":");
  }
}
