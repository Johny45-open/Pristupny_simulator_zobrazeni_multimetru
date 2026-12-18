class ContinuityService {
  static const double thresholdOhms = 10.0;

  static bool isContinuity(double ohms) => ohms.abs() < thresholdOhms;
}