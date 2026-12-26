// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'package:env_example/src/mode.dart';
import 'package:fiber_env/fiber_env.dart';

part '../gen/env/configuration.g.dart';

@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'API_URL')
  static const String apiUrl = _$Configuration.apiUrl;
  @EnvKey(name: 'TIMEOUT_SECONDS')
  static const int timeoutSeconds = _$Configuration.timeoutSeconds;
  @EnvKey(name: 'RETRY_FACTOR', defaultValue: 2.0)
  static const double retryFactor = _$Configuration.retryFactor;
  @EnvKey(name: 'LOGS_ENABLED')
  static const bool isLogEnabled = _$Configuration.isLogEnabled;
  @EnvKey(name: 'MODE')
  static const Mode mode = _$Configuration.mode;
  @EnvKey(name: 'LANGUAGES')
  static const List<String> languages = _$Configuration.languages;
  @EnvKey(name: 'PAGE_SIZE', defaultValue: 20)
  static const int pageSize = _$Configuration.pageSize;
  @EnvKey(name: 'SENTRY_DSN')
  static const String? sentryDsn = _$Configuration.sentryDsn;
  static const Duration timeout = Duration(seconds: timeoutSeconds);
}
