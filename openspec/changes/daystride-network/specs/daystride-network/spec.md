# Spec Delta

## Purpose

Defines DayStride's network layer — an injectable HTTP transport abstraction, a
deterministic retry policy, and a cloud companion provider that builds
OpenAI-compatible chat requests, keeps the injected API key out of every error
and reply, and can be fully verified offline with a stub transport.

## ADDED Requirements

### Requirement: HTTP transport contract

`HTTPRequest` SHALL be a public `Sendable`, `Equatable` value type with `url`
(`URL`), `method` (`String`, defaulting to `POST`), `headers`
(`[String: String]`, defaulting to empty), and `body` (`Data?`). `HTTPResponse`
SHALL be a public `Sendable`, `Equatable` value type with `statusCode` (`Int`)
and `body` (`Data`). `HTTPTransport` SHALL be a `Sendable` protocol exposing
`send(_:) async throws -> HTTPResponse`. `TransportError` SHALL be a public
`Error`, `Equatable`, `Sendable` enum with the cases `notConnected`, `timedOut`,
and `invalidResponse`.

#### Scenario: A request carries its configured fields

- **WHEN** a `HTTPRequest` is built with a URL, method, headers, and body
- **THEN** each field is readable and equals the value it was constructed with

### Requirement: Retry policy

`RetryPolicy` SHALL be a public `Sendable`, `Equatable` value type with
`maxAttempts` (`Int`, default 3) and `baseDelayMilliseconds` (`Int`, default
500). `delayMilliseconds(afterAttempt:)` SHALL return the base delay for the
first retry and grow linearly thereafter (base multiplied by the attempt
number), clamped into the inclusive range 0 through 5000.

#### Scenario: Delay grows linearly with the attempt number

- **WHEN** the base delay is 500 and the attempt numbers are 1, 2, and 3
- **THEN** the returned delays are 500, 1000, and 1500

#### Scenario: Delay is clamped to the upper bound

- **WHEN** the computed delay would exceed 5000 milliseconds
- **THEN** the returned delay is 5000

### Requirement: Cloud provider request construction and secret handling

`CloudCompanionProvider` SHALL be a public `CompanionProvider` with `layer`
equal to `cloud`, initialized with an injected transport, endpoint URL, API key,
model name, retry policy, and an injectable sleep function. It SHALL send an
OpenAI-compatible chat body containing `model`, `stream` equal to `false`, and
two messages (a system message first, then the user message). The system message
SHALL be composed from the companion context and SHALL state only facts whose
fields are present; when `todayCompletionRate` is `nil` the system message SHALL
NOT contain the word 完成度. The request SHALL carry an
`Authorization: Bearer <apiKey>` header and a `content-type: application/json`
header. The API key SHALL be used only to build that header and SHALL NOT appear
in any error, log, or reply text.

#### Scenario: The request body is an OpenAI-compatible chat body

- **WHEN** the provider sends a request
- **THEN** the body JSON contains the model, `stream` false, and a system message followed by the user message

#### Scenario: The request carries bearer authorization and JSON content type

- **WHEN** the provider sends a request with an injected key
- **THEN** the headers contain `Authorization: Bearer <injected key>` and `content-type: application/json`

#### Scenario: The system prompt states completion facts when available

- **WHEN** the context has a non-nil completion rate
- **THEN** the system message contains the word 完成度

#### Scenario: The system prompt omits completion facts when unavailable

- **WHEN** the context completion rate is nil
- **THEN** the system message does not contain the word 完成度

#### Scenario: The API key never leaks

- **WHEN** any failure path produces an error or any success path produces a reply
- **THEN** neither the error description nor the reply text contains the injected key

### Requirement: Cloud provider response handling and retry semantics

A successful response's `choices[0].message.content` SHALL be trimmed and
returned as a reply with layer `cloud` and `isFallback` false. Missing choices,
missing content, an unparseable body, or blank content SHALL raise
`ProviderError.emptyOutput` without retry. Status 401 or 403 SHALL raise
`ProviderError.unavailable` without retry. Status 429 or 5xx SHALL be retried
according to the retry policy, raising `ProviderError.unavailable` once attempts
are exhausted. Other 4xx statuses SHALL raise `ProviderError.unavailable`
without retry. A transport `timedOut` SHALL be retried, raising
`ProviderError.timeout` once attempts are exhausted; a transport `notConnected`
SHALL be retried, raising `ProviderError.unavailable` once attempts are
exhausted. The injected sleep function SHALL be awaited between retries.

#### Scenario: A normal response yields the trimmed content

- **WHEN** the transport returns a valid chat response whose content has surrounding whitespace
- **THEN** the provider returns the trimmed content with layer cloud and isFallback false

#### Scenario: Missing choices yields empty output

- **WHEN** the response body lacks the choices field
- **THEN** the provider raises `ProviderError.emptyOutput`

#### Scenario: Empty content yields empty output

- **WHEN** the response content is an empty string
- **THEN** the provider raises `ProviderError.emptyOutput`

#### Scenario: A non-JSON body yields empty output

- **WHEN** the response body is not valid JSON
- **THEN** the provider raises `ProviderError.emptyOutput`

#### Scenario: Unauthorized is not retried

- **WHEN** the transport returns status 401
- **THEN** the provider raises `ProviderError.unavailable` after exactly one request

#### Scenario: Rate limiting retries then succeeds

- **WHEN** the transport returns 429 and then a valid success
- **THEN** the provider returns the success text after exactly two requests

#### Scenario: Exhausted rate limiting yields unavailable

- **WHEN** the transport returns 429 for every attempt
- **THEN** the provider raises `ProviderError.unavailable` after exactly maxAttempts requests

#### Scenario: A single server error retries then succeeds

- **WHEN** the transport returns a 5xx status once and then a valid success
- **THEN** the provider returns the success text

#### Scenario: Exhausted timeouts yield timeout

- **WHEN** the transport throws `timedOut` for every attempt
- **THEN** the provider raises `ProviderError.timeout`

#### Scenario: Exhausted connection failures yield unavailable

- **WHEN** the transport throws `notConnected` for every attempt
- **THEN** the provider raises `ProviderError.unavailable`
