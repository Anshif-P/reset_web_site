# State Management Guideline

This project relies on **Bloc** for state management. To keep widget rebuilds efficient and manageable, use the following components when creating new features or migrating existing code:

## Sectional States

Use the classes from `lib/common/state/base_state.dart` to define states that carry a `UiSectionStatus`. This allows a bloc to hold a single status value describing which section of the UI is affected and the current request status (`loading`, `success`, etc.).

Steps:

1. Create an enum listing the different UI sections for the feature (e.g. `LoginSection.form`, `LoginSection.submitButton`).
2. Include a `UiSectionStatus<YourSectionEnum>` property in the state class and extend/implement `SectionalState`.
3. Update the status in your bloc whenever an action is performed that should rebuild a specific section.

## Sectional Bloc Builder

Wrap UI components using `SectionalBlocBuilder` (`lib/common/widget/sectional_bloc_builder.dart`). It listens only to the specified section(s) and rebuilds when the state updates those sections. This keeps unrelated parts of the UI from rebuilding.

Example:

```dart
SectionalBlocBuilder<MyBloc, MyState, LoginSection>(
  sections: [LoginSection.submitButton],
  builder: (context, state) {
    if (state.uiStatus.isLoading) {
      return const CircularProgressIndicator();
    }
    return ElevatedButton(
      onPressed: () => context.read<MyBloc>().add(SubmitPressed()),
      child: const Text('Submit'),
    );
  },
)
```

### Advantages

- **Granular updates**: Only the widgets tied to the updated section are rebuilt.
- **Cleaner state**: Consolidates status and section information into one property.
- **Easier migrations**: Existing blocs can be refactored incrementally by migrating one section at a time.

Follow these patterns whenever implementing new features or migrating existing screens to maintain consistency across the codebase.

## Optimistic state updates

When performing mutation API calls such as `POST`, `PUT` or `DELETE`, update the Bloc
state before invoking the use case. This gives the UI immediate feedback. If the
request fails, revert back to the previous state so the UI stays consistent.

please read lib/common/custom_bloc for more information.
