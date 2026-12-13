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

import 'package:env_example/env_example.dart';
import 'package:test/test.dart';

void main() {
  test('the values of .env are typed constants', () {
    expect(Configuration.apiUrl, 'https://staging.example.com');
    expect(Configuration.timeoutSeconds, 30);
    expect(Configuration.retryFactor, 1.5);
    expect(Configuration.isLogEnabled, isTrue);
    expect(Configuration.mode, Mode.staging);
    expect(Configuration.languages, <String>['fr', 'en', 'de']);
  });

  test('a missing key gives its default, or null for a nullable field', () {
    expect(Configuration.pageSize, 20);
    expect(Configuration.sentryDsn, isNull);
  });

  test('the constants build other constants', () {
    const endpoint = '${Configuration.apiUrl}/v1';
    const languages = <String>[...Configuration.languages, 'it'];
    const isRelease = Configuration.mode == Mode.production;

    expect(endpoint, 'https://staging.example.com/v1');
    expect(languages, <String>['fr', 'en', 'de', 'it']);
    expect(isRelease, isFalse);
    expect(Configuration.timeout, const Duration(seconds: 30));
  });
}
