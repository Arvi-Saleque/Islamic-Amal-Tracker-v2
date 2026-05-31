# Auth Application

Coordinating auth logic, session management, and state notification.

## Key Rules & Responsibilities

- Coordinates authentication actions (login, logout, sign-up, password reset).
- Exposes authentication state/providers to the rest of the application.
- Triggers notifications to other modules (e.g., clearing databases on logout, initializing sync on login).
