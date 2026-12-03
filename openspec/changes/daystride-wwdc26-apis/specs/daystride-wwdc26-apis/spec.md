# Spec Delta

## Purpose

Defines how DayStride adopts three iOS 27 SwiftUI capabilities — swipeable rows
inside a scroll container, a navigation bar that minimises on scroll, and a
toolbar overflow menu — behind availability-guarded view modifiers so that the
iOS 17 deployment target keeps its existing behaviour.

## ADDED Requirements

### Requirement: Availability-guarded modifiers

`App/Views/AvailabilityModifiers.swift` SHALL define two private `ViewModifier`
types and two `View` extension methods, `daystrideSwipeActionsContainer()` and
`daystrideMinimizingNavigationBar()`. Each modifier SHALL wrap its iOS 27 call in
an `if #available(iOS 27.0, *)` check and SHALL return the unchanged content on
older systems. The deployment target SHALL remain iOS 17.0 and no feature SHALL
be removed to make older versions compile.

#### Scenario: Older systems keep the original behaviour

- **WHEN** the app runs on iOS 17 through 26
- **THEN** both modifiers return the content unchanged and the screens behave exactly as before

#### Scenario: iOS 27 applies the new behaviour

- **WHEN** the app runs on iOS 27 or later
- **THEN** the swipe container and toolbar minimisation behaviours are applied

### Requirement: Swipeable companion messages

The companion screen SHALL apply `swipeActionsContainer()` to the scroll view that
holds the message bubbles and SHALL attach a trailing `swipeActions` group with a
`复制` button to each message row, allowing a full swipe and writing the message
text to the pasteboard. The container modifier SHALL be attached to the scroll
view rather than to individual rows. Existing message layout, send behaviour, and
empty-state copy SHALL remain unchanged.

#### Scenario: A message can be copied by swiping

- **WHEN** the user swipes a message row on iOS 27
- **THEN** a `复制` action is revealed and invoking it places the message text on the pasteboard

#### Scenario: Only one row stays open

- **WHEN** the user swipes a second row while another is expanded
- **THEN** the previously expanded row collapses

### Requirement: Minimising navigation bar and toolbar overflow

The today screen SHALL apply the navigation-bar minimisation modifier after its
navigation title, and SHALL provide a toolbar overflow menu containing a
`生成本周默认计划` button that calls the environment's default-plan bootstrap, both
guarded by an iOS 27 availability check. All existing today-screen modifiers —
refresh on appearance, the two sheets, and the motion task — SHALL remain in
place.

#### Scenario: The navigation bar collapses while scrolling

- **WHEN** the user scrolls down the today list on iOS 27
- **THEN** the navigation bar minimises and restores as the list returns to the top

#### Scenario: The overflow menu offers plan bootstrap

- **WHEN** the user opens the toolbar overflow menu on iOS 27
- **THEN** a `生成本周默认计划` action is offered and invoking it generates the week's default plan

#### Scenario: Older systems show no extra toolbar

- **WHEN** the today screen runs below iOS 27
- **THEN** no overflow menu is added and the existing navigation title and sheets are unchanged
