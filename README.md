# 25BCS043
Student repository - JANANDHENI V - 25BCS043

# Calendarcraft

## Domain

Personal productivity, calendar management, appointment scheduling, and meeting availability.

## Description

Calendarcraft is a cross-platform Flutter calendar and scheduling demonstration application. It combines local events, connected calendar demo events, public booking reservations, availability recommendations, focus-time reservations, reminders, and personalized application settings in one interface.

The current implementation is a local demonstration. Google Calendar and Apple Calendar connections, public booking URLs, account storage, and reminders use local demo behavior rather than production OAuth, CalDAV, hosting, backend APIs, or OS notification services.

## Outcome

The application demonstrates how a complete calendar experience can help a user:

- View and navigate schedules across day, week, month, and year periods.
- Create, modify, remove, search, and filter scheduled activities.
- Detect appointment conflicts.
- Find convenient meeting slots.
- Automatically reserve uninterrupted focus sessions.
- Manage local account and calendar connection demos.
- Accept public appointment reservations.
- Generate personalized booking link records.
- Configure meeting, focus, reminder, and application preferences.
- Use a responsive interface on smartphones and tablets.

## App Features

- Professional welcome screen and responsive app shell.
- Calendar navigation for day, week, month, and year.
- Today shortcut and selectable dates.
- Create, edit, and remove events with date and time inputs.
- Conflict detection before confirming overlapping appointments.
- Search by event title, description, or source.
- Category filters for Calendarcraft, Google Calendar, Apple Calendar, and public bookings.
- Today and upcoming event overview.
- Smart meeting availability finder.
- Convenient meeting-slot recommendations.
- Configurable work hours, meeting duration, buffer, and preferred meeting window.
- Automatic 30-minute, 1-hour, 1.5-hour, or 2-hour focus-session reservation.
- Configurable focus title, duration, and preferred focus window.
- Local account registration, login, logout, password change, and deletion demo.
- Google Calendar and Apple Calendar local connection demo.
- Automatic combining of connected calendar demo events.
- Public appointment booking interface with guest name and email.
- Local booking conflict prevention.
- Personalized booking URL/link records.
- Configurable appointment reminder lead time.
- In-app upcoming appointment alert dialog.
- Application theme, week-start, calendar density, and overview preferences.
- Smartphone bottom navigation and tablet NavigationRail layout.

## Learnings

- Designing a responsive Flutter interface for both phones and tablets.
- Managing state across calendar views, activities, filters, preferences, and booking flows.
- Applying date/time calculations for periods, availability, conflicts, and reminders.
- Building local persistence with Shared Preferences.
- Using secure password hashing concepts with PBKDF2-HMAC-SHA256 and random salts.
- Structuring a Flutter application into screens and reusable services.
- Handling validation, duplicate records, empty states, confirmations, and error feedback.
- Separating local demo behavior from production authentication, OAuth, CalDAV, hosting, and notification requirements.
- Creating accessible, understandable user flows for complex scheduling tasks.

## Technology Used

- Flutter
- Dart
- Material 3 / Material UI
- Shared Preferences
- Crypto package
- Flutter Test
- Flutter Lints
- StatefulWidget and ValueNotifier state management
- Local JSON persistence
- PBKDF2-HMAC-SHA256 password hashing
- Responsive LayoutBuilder, NavigationBar, and NavigationRail

## End-User Parameters

| Parameter | Description |
|---|---|
| Target users | Students, professionals, freelancers, meeting hosts, and individuals managing personal schedules |
| Device types | Smartphones and tablets |
| Platform | Flutter cross-platform application |
| Account mode | Local demo account management |
| Calendar sources | Calendarcraft local events, Google Calendar demo connections, Apple Calendar demo connections, and public booking reservations |
| Scheduling period | Day, week, month, or year |
| Meeting duration | 30 minutes, 1 hour, or 1.5 hours |
| Focus duration | 30 minutes, 1 hour, 1.5 hours, or 2 hours |
| Work hours | Configurable start and end hour |
| Preferred meeting window | Configurable start and end hour |
| Preferred focus window | Configurable start and end hour |
| Reminder lead time | 5 minutes, 15 minutes, 30 minutes, or 1 hour |
| Theme | System, light, or dark |
| Week start | Monday or Sunday |
| Calendar density | Standard or compact |
| Overview visibility | Show or hide Today & upcoming |
| Booking guest details | Full name and email address |
| Current production limits | No real OAuth, CalDAV, public hosting, backend API, payment, email delivery, or OS notification scheduling |

## Current Demo Limitations

- Google Calendar and Apple Calendar connections do not perform real OAuth or CalDAV synchronization.
- Public booking URLs are local demo URL records and do not resolve on the internet.
- Public bookings are stored locally and are not confirmed by a server.
- Account passwords are hashed locally; this is not a production authentication system.
- Reminders appear in-app when the app is open; OS notifications and background alerts require platform notification setup.
- Email notifications and payment processing are not configured.
