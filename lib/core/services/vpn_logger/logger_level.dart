enum LoggerLevel {
  trace,
  debug,
  info,
  notice,
  warning,
  error,
  critical;

  int get priority {
    switch (this) {
      case LoggerLevel.trace:
        return 0;
      case LoggerLevel.debug:
        return 100;
      case LoggerLevel.info:
        return 200;
      case LoggerLevel.notice:
        return 300;
      case LoggerLevel.warning:
        return 400;
      case LoggerLevel.error:
        return 500;
      case LoggerLevel.critical:
        return 600;
    }
  }
}