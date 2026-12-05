# Fleetora Vehicle Management System

Fleetora is a web-based fleet management application built for Stark Group. It brings vehicle records, drivers, documents, maintenance history, and fleet summaries into one place.

This repository contains the Flutter Web frontend. The application uses a separate Spring Boot backend and PostgreSQL database for its data and API.

## Features

### Vehicles

- View, search, filter, sort, and paginate vehicle records.
- Register, edit, and delete vehicles.
- Track vehicle status: **Active**, **Inactive**, or **Maintenance**.
- View vehicle details, assign a driver, and manage vehicle documents and maintenance history.
- Validate duplicate vehicle numbers through the backend.

### Drivers

- Browse and search drivers.
- Add, edit, view, and delete driver records.
- Assign a driver to a vehicle and change the assignment when needed.

### Documents and maintenance

- Upload and manage vehicle documents, including registration, tax token, insurance, and fitness certificates.
- Track document expiry and see valid, expiring, or expired status.
- Record maintenance dates, types, cost, workshop or vendor, and notes.
- Review maintenance history for each vehicle.

### Dashboard and access

- Review fleet and driver totals, vehicle status, document expiry, and maintenance summaries.
- Sign in with an **ADMIN** or **SUPER_ADMIN** account.
- Manage admin accounts as a **SUPER_ADMIN**.
- Use protected application routes and role-aware navigation.
- Restore sessions and refresh access tokens automatically.

## Technology

- **Flutter Web** and Dart
- **Riverpod** for state management
- **GoRouter** for navigation
- **Dio** for REST API requests
- **shadcn_ui** for the interface
- **Spring Boot** backend with PostgreSQL (separate repository)

## Run locally

### Requirements

- Flutter with a Dart SDK compatible with the version in [`pubspec.yaml`](pubspec.yaml)
- A running Fleetora Spring Boot API
- PostgreSQL configured for the backend

From the frontend directory, install dependencies and run the web app:

```bash
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8080
```

The API base URL is a compile-time setting. If your backend runs elsewhere, replace `http://localhost:8080` with its base URL. The backend must also allow the frontend's browser origin through its CORS configuration.

### Demo credentials

The login screen always shows a **Demo Credentials** section in debug and release builds. The **Use Demo Credentials** button fills the email and password fields with the configured demo account. Values can be overridden at build time with `--dart-define=DEMO_ADMIN_EMAIL=...` and `--dart-define=DEMO_ADMIN_PASSWORD=...`.

For example, to run with custom development demo values:

```bash
flutter run -d chrome \
  --dart-define=API_BASE_URL=http://localhost:8080 \
  --dart-define=DEMO_ADMIN_EMAIL=admin@example.local \
  --dart-define=DEMO_ADMIN_PASSWORD=change-me
```

Use credentials that exist in your local backend database. The demo section only fills the login form; it does not create an account.

## Build for deployment

Pass the deployed backend URL when building the web release:

```bash
flutter build web --release \
  --dart-define=API_BASE_URL=https://your-api.example.com \
  --dart-define=APP_ENV=prod
```

The web build is written to `build/web`. Configure your static hosting service to serve that directory and route application paths back to `index.html` so GoRouter links work after a page reload. Configure the backend's allowed CORS origin to match the deployed frontend URL.

### Deploy with Netlify

This repository includes a [`netlify.toml`](netlify.toml) for building and publishing the Flutter web app. Install Netlify's **Flutter SDK** build plugin for the site so the Flutter SDK is available during builds. The release build uses `https://fleetora-api-8ben.onrender.com` as its API base URL by default. To override it, set the `API_BASE_URL` environment variable in Netlify and trigger a new deploy. Use the public backend HTTPS URL, not the internal PostgreSQL URL. The backend must allow the final Netlify site origin in `CORS_ALLOWED_ORIGINS`.

The demo values must match an account that exists in the backend. Flutter embeds `--dart-define` values in the built web app, and the login page displays them in every environment. Anyone who can access the public site can inspect and use this account, so only use it with experimental data and rotate the password if it stops being a demo credential.

## Project structure

```text
lib/
  core/
    config/       Compile-time app configuration and API paths
    network/      Dio client and API error handling
    router/       GoRouter setup and route protection
    theme/        Shared application theme
  features/
    auth/         Login, session, token handling, and admin management
    dashboard/    Fleet summaries and dashboard visualizations
    vehicles/     Vehicle list, forms, details, and driver assignment
    drivers/      Driver management
    documents/    Vehicle document upload and expiry tracking
    maintenance/  Maintenance records and history
    settings/     Application settings screen
  shared/
    models/       Models shared between features
    widgets/      App shell, navigation, and common UI states
test/             Widget, feature, authentication, and flow tests
```

Each feature keeps its models, repository, providers, screens, and widgets together. Repositories call the shared API client; Riverpod providers expose data to screens. The app shell and sidebar provide shared navigation around the protected pages.

## Authentication and token handling

The frontend calls the backend's login, refresh, logout, current-user, and admin-creation endpoints. It keeps the access token in memory and attaches it to protected API requests. The Dio interceptor coordinates concurrent refresh attempts, retries a failed request once after a successful refresh, and clears the session when refresh fails.

On supported secure browser contexts, the web token store encrypts the refresh token with Web Crypto and stores the encrypted payload and non-exportable key in IndexedDB. If secure browser storage is unavailable, the refresh token stays in memory for that session. Passwords are not persisted by the frontend.

The backend remains responsible for enforcing authorization. Frontend role checks control navigation and screen access for **SUPER_ADMIN** features, but they do not replace backend security.

## Checks

Run the static analyzer and tests from the frontend directory:

```bash
flutter analyze
flutter test
```

## Repository

[Stark Group VMS Flutter frontend](https://github.com/md-musa/stark-group-vms-frontend)
