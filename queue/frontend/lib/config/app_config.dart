const DEFAULT_API_URL = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://10.0.2.2:8080',
);
const REQUEST_TIMEOUT = Duration(seconds: 20);
const SYNC_INTERVAL = Duration(seconds: 30);
const BOARD_REFRESH = Duration(seconds: 15);
