# Contributing Guide

## Project Structure

The project follows a feature-based architecture with the following structure:

```
lib/
├── core/           # Core functionality, constants, and utilities
├── features/       # Feature modules
│   └── [feature]/
│       ├── data/   # Data layer (repositories, data sources)
│       ├── domain/ # Domain layer (models, use cases)
│       └── presentation/ # Presentation layer (screens, widgets)
├── routes/         # Route definitions
├── theme/          # Theme configuration
├── widgets/        # Reusable widgets
└── utils/          # Utility functions and helpers
```

## Code Style

- Use meaningful variable and function names
- Follow the Dart style guide: https://dart.dev/guides/language/effective-dart/style
- Use proper indentation (2 spaces)
- Maximum line length: 80 characters
- Use single quotes for strings
- Prefer const constructors where possible
- Use final for variables that won't be reassigned

## Naming Conventions

- Files: Use snake_case (e.g., `user_profile_screen.dart`)
- Classes: Use PascalCase (e.g., `UserProfileScreen`)
- Variables and functions: Use camelCase (e.g., `userProfile`)
- Constants: Use SCREAMING_SNAKE_CASE (e.g., `MAX_RETRY_COUNT`)

## Widget Guidelines

- Keep widgets small and focused
- Use StatelessWidget when possible
- Extract reusable widgets into separate files
- Use meaningful widget names that describe their purpose
- Document complex widget behavior

## State Management

- Use Provider for state management
- Keep business logic separate from UI
- Use immutable state objects
- Handle loading and error states properly

## Testing

- Write unit tests for business logic
- Write widget tests for UI components
- Test error cases and edge conditions
- Maintain good test coverage

## Documentation

- Document public APIs
- Use clear and concise comments
- Update README.md with new features
- Document complex algorithms or business logic

## Git Workflow

- Create feature branches from main
- Use meaningful commit messages
- Keep commits focused and atomic
- Create pull requests for code review
- Ensure all tests pass before merging

## Performance

- Avoid unnecessary rebuilds
- Use const constructors where possible
- Optimize image assets
- Profile and optimize performance-critical code

## Security

- Never commit sensitive information
- Use environment variables for secrets
- Validate all user input
- Follow security best practices

## Accessibility

- Use semantic labels
- Support screen readers
- Ensure proper contrast ratios
- Test with accessibility tools

## Internationalization

- Use string resources
- Support RTL layouts
- Consider cultural differences
- Test with different locales
