# Spec Delta

## Purpose

Defines DayStride's companion-dialogue foundation — the context and reply data
contracts, the four-layer provider abstraction, the template fallback's strict
information boundary, and the sequential orchestration with graceful
degradation — so future model-backed providers plug in without changing the
engine.

## ADDED Requirements

### Requirement: Companion context contract

A `CompanionContext` SHALL be a public, `Codable`, `Sendable`, `Equatable`
value type carrying `todayCompletionRate` (`Double?`, `nil` when the day has no
plan), `streakDays` (`Int`), `plannedUnitCount` (`Int`),
`checkedInUnitCount` (`Int`), and `recentSubjects` (`[String]`, at most five
recently checked-in subjects, truncated by the caller).

#### Scenario: CompanionContext round-trips through Codable

- **WHEN** a `CompanionContext` is encoded and decoded back
- **THEN** the decoded value equals the original

### Requirement: Provider abstraction and reply model

`CompanionProvider` SHALL be a `Sendable` protocol exposing `layer` of type
`ProviderLayer` and `respond(to:userMessage:) async throws -> CompanionReply`.
`ProviderLayer` SHALL be a public `String`-backed `Codable`, `Sendable`,
`CaseIterable` enum with exactly the cases `classifier`, `onDevice`, `cloud`,
and `template`. `CompanionReply` SHALL be a public `Codable`, `Sendable`,
`Equatable` value type with `text` (`String`), `layer` (`ProviderLayer`), and
`isFallback` (`Bool`). `ProviderError` SHALL be a public `Error`, `Equatable`,
`Sendable` enum with at least the cases `emptyOutput`, `unavailable`, and
`timeout`.

#### Scenario: CompanionReply round-trips through Codable

- **WHEN** a `CompanionReply` is encoded and decoded back
- **THEN** the decoded value equals the original, including layer and fallback flag

#### Scenario: ProviderLayer exposes the four layers

- **WHEN** `ProviderLayer.allCases` is inspected
- **THEN** it contains exactly classifier, onDevice, cloud, and template

### Requirement: Template fallback information boundary

`TemplateFallbackProvider` SHALL be a `CompanionProvider` whose `layer` is
`template` and whose replies set `isFallback` to `true`. It SHALL compose
Chinese reply text only from facts already present in the context, SHALL NOT
invent subjects, numbers, or events, SHALL NOT offer medical or psychological
diagnosis, and SHALL return text no longer than 200 characters without emoji
and without stacked exclamation marks. A `userMessage` that is empty or
whitespace-only SHALL be rejected with `ProviderError.emptyOutput`; the
provider SHALL NOT return empty text. When `todayCompletionRate` is `nil` the
reply SHALL NOT claim any completed percentage.

#### Scenario: Full completion is acknowledged without a zero claim

- **WHEN** the template fallback responds with `todayCompletionRate` equal to 1.0
- **THEN** the text conveys that everything planned was completed and does not contain the phrase "完成 0"

#### Scenario: Zero completion is not described as full completion

- **WHEN** the template fallback responds with `todayCompletionRate` equal to 0.0
- **THEN** the text does not contain the phrase "全部完成"

#### Scenario: A day without a plan mentions no percentage

- **WHEN** the template fallback responds with `todayCompletionRate` equal to nil
- **THEN** the text contains no digits and no percentage sign

#### Scenario: Whitespace-only user message is rejected

- **WHEN** the template fallback responds with a user message consisting only of whitespace
- **THEN** it raises `ProviderError.emptyOutput`

#### Scenario: Long user message still yields bounded output

- **WHEN** the template fallback responds to a very long user message
- **THEN** the returned text is at most 200 characters

#### Scenario: Template output contains no emoji

- **WHEN** the template fallback produces any reply
- **THEN** the text contains no emoji-presentation Unicode scalars

### Requirement: Companion engine orchestration

`CompanionEngine` SHALL be a public `Sendable` value type initialized with an
ordered provider list and a fallback provider, exposing
`reply(to:userMessage:) async -> CompanionReply` that NEVER throws. It SHALL
try providers strictly in order (no concurrent racing, for reproducibility),
returning the first reply whose text is non-blank after trimming. When every
provider throws or returns blank text it SHALL consult the fallback; when the
fallback likewise fails it SHALL return the constant reply
`今天先把最小的一件事做完就好。` with layer `template` and `isFallback` true.

#### Scenario: The first successful provider short-circuits the chain

- **WHEN** the first provider returns a non-blank reply
- **THEN** the engine returns that reply and the remaining providers are not called

#### Scenario: A throwing provider falls through to the next one

- **WHEN** a provider throws and a later provider returns a non-blank reply
- **THEN** the engine returns the later provider's reply

#### Scenario: Blank provider text is treated as a failure

- **WHEN** a provider returns text that is only whitespace and a later provider returns a usable reply
- **THEN** the engine skips the blank reply and returns the later provider's reply

#### Scenario: All providers failing uses the configured fallback

- **WHEN** every provider throws and the configured fallback returns a reply
- **THEN** the engine returns the fallback's reply

#### Scenario: Fallback failure yields the constant reply

- **WHEN** every provider and the fallback all fail
- **THEN** the engine returns the constant reply 今天先把最小的一件事做完就好。 with layer template and isFallback true

#### Scenario: Empty provider list still returns a reply

- **WHEN** the engine is created with no providers and the fallback fails
- **THEN** `reply` returns the constant reply without throwing
