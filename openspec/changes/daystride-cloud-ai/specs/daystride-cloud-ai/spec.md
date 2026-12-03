# Spec Delta

## Purpose

Defines how DayStride turns a user-supplied DeepSeek API key into an active cloud
companion: a validated provider factory in the core package, a keychain-backed
secret store in the app, environment methods that rebuild the companion engine
when the key changes, and the settings and companion screens that surface the key
state and reply provenance.

## ADDED Requirements

### Requirement: Cloud provider factory

`CloudProviderFactory` SHALL expose `defaultEndpointString`
(`https://api.deepseek.com/chat/completions`) and `defaultModel`
(`deepseek-chat`), and a function
`makeProvider(apiKey:endpointString:model:transport:)` returning an optional
`CloudCompanionProvider`. It SHALL return nil when the trimmed key is empty, when
the endpoint string does not parse as a URL or its scheme is not `https`, or when
the trimmed model is empty; otherwise it SHALL construct the provider with the
given transport, endpoint, key, and model. It SHALL NOT perform network
connectivity checks, logging, printing, or error persistence.

#### Scenario: Missing or blank key yields no provider

- **WHEN** the key is empty or consists only of whitespace
- **THEN** `makeProvider` returns nil

#### Scenario: A non-HTTPS or unparsable endpoint is rejected

- **WHEN** the endpoint string is not a valid URL or does not use the `https` scheme
- **THEN** `makeProvider` returns nil

#### Scenario: A blank model name is rejected

- **WHEN** the model string is empty or whitespace only
- **THEN** `makeProvider` returns nil

#### Scenario: Valid input produces a cloud provider

- **WHEN** the key, endpoint, and model are all valid
- **THEN** the factory returns a provider whose layer is `cloud`, and a request sent through it carries the endpoint URL and a bearer authorization header

### Requirement: Keychain-backed key storage

`KeychainSecretStore` SHALL store the DeepSeek key as a generic-password item
under the service `com.2451316.DayStride` and account `deepseek-api-key`, without
the synchronizable attribute. `save(_:)` SHALL delete any existing item (treating
`errSecItemNotFound` as success) before adding the new item with
`kSecAttrAccessibleAfterFirstUnlock`, and SHALL report success as a boolean.
`load()` SHALL return the stored UTF-8 string or nil. `clear()` SHALL return true
both when an item was deleted and when none existed. No method SHALL log, print,
or otherwise expose the stored value.

#### Scenario: Saving replaces an existing key

- **WHEN** a key is saved while another value already exists for the same service and account
- **THEN** the old item is deleted, the new value is stored, and the call reports success

#### Scenario: Reading back an absent key

- **WHEN** nothing has been stored
- **THEN** `load()` returns nil and `clear()` still reports success

### Requirement: Key state and companion rebuilding in the app

`AppEnvironment.companion` SHALL become a mutable read-only property rebuilt from
the current key, and `AppEnvironment` SHALL expose `cloudKeyPresent`, initialized
from whether the stored key is non-blank. `rebuildCompanion(apiKey:)` SHALL build
the provider through `CloudProviderFactory` and assemble a `CompanionEngine` with
that single provider when present, or with an empty provider list otherwise, and
SHALL always keep `TemplateFallbackProvider` as the fallback. `saveCloudKey(_:)`
SHALL trim the input: when blank it SHALL behave like `clearCloudKey()`; when
saving succeeds it SHALL mark the key present, rebuild the engine, and report
`云端陪伴已启用`; when saving fails it SHALL report
`密钥保存失败，请稍后再试` without rebuilding. `clearCloudKey()` SHALL clear the
stored key, mark it absent, rebuild the engine without a provider, and report
`已关闭云端陪伴`. Initialization SHALL rebuild the engine from the stored key at
the end.

#### Scenario: Saving a key enables the cloud layer immediately

- **WHEN** the user saves a non-blank key and the keychain accepts it
- **THEN** the engine is rebuilt with the cloud provider and the notice reports that cloud companionship is enabled

#### Scenario: Clearing a key falls back to the template

- **WHEN** the key is cleared
- **THEN** the engine holds no providers, the template fallback remains, and the notice reports that cloud companionship is disabled

#### Scenario: A failed save keeps the previous engine

- **WHEN** the keychain rejects the new key
- **THEN** the engine is not rebuilt and the notice reports the save failure

### Requirement: Key settings and reply provenance

The settings screen SHALL add a cloud section explaining that the key is stored
only in the local keychain and never written into the repository or build
artifacts, a secure text field for the key, a save-and-enable button that submits
the draft and clears the field, a status line plus a destructive clear button when
a key is present, and `当前使用本地模板回复` when no key is present, with no
connectivity test button. The companion screen SHALL show a caption line under
each reply bubble reading `云端回复` for cloud replies and `本地模板回复`
otherwise, SHALL keep user messages free of a provenance line, and SHALL use
`直接问我今天怎么安排。` as the empty-state text when a key is present and
`未配置密钥，先用本地模板陪你聊。` otherwise. All new text SHALL be Chinese
without emoji.

#### Scenario: A cloud reply is labelled as cloud

- **WHEN** the reply's layer is cloud
- **THEN** the bubble shows the cloud provenance caption

#### Scenario: A fallback reply is labelled as local

- **WHEN** the reply comes from the template layer
- **THEN** the bubble shows the local-template provenance caption and user messages show no caption

#### Scenario: The empty state follows the key state

- **WHEN** the conversation is empty
- **THEN** the placeholder asks the question directly when a key exists and explains the missing key otherwise
