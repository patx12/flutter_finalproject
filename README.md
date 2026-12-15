# Orange Crush Mobile

Flutter car-rental app for customers, admins, and super admins, backed by
Firebase Authentication, Cloud Firestore, and Firebase Storage.

## Run

```bash
flutter pub get
flutter run
```

## Demo admin login

All three apps sign in to Firebase Auth with the built-in accounts
(`admin@orangecrush.com` / `admin123` for admin,
`superadmin@orangecrush.com` / `super123` for super admin), or with a real
account whose Firestore user doc has an admin/staff/super_admin role.
The auth user is auto-created on first built-in login if missing.
The web portals live in `admin_web/` and `super_admin_web/`.

## Social sign-in

Google, Facebook, and Apple sign-in/sign-up are implemented in
`lib/features/auth/`. Provider credentials still need to be added to the
Firebase project and native projects. Follow
[`SOCIAL_LOGIN_SETUP.md`](SOCIAL_LOGIN_SETUP.md).

## Launcher icon and splash screen

The branded artwork lives in `assets/icon/`:

- `app_icon.png` — full launcher icon
- `app_icon_foreground.png` — Android adaptive-icon foreground
- `logo_mark.png` — in-app logo and splash mark

Regenerate Android/iOS/web/Windows/macOS icons after changing the artwork:

```bash
dart run flutter_launcher_icons
```

Android launch and Android 12+ splash resources are in
`android/app/src/main/res/`, and the iOS launch screen is
`ios/Runner/Base.lproj/LaunchScreen.storyboard`.

## Product behaviour

- Customers can browse the fleet before KYC verification; booking unlocks
  after approval.
- Availability uses a compact single-month calendar with previous/next month
  arrows.
- First come, first serve: the first customer to submit valid payment proof
  wins an overlapping reservation. Other overlapping `pending_payment` holds
  are released and the affected customer is notified in-app.
- Customers can also cancel their own reservation before the vehicle is handed
  over (`pending_payment` through `ready_for_release`). The cancellation reason
  is stored on the booking, the vehicle is released, and paid bookings are
  flagged `refundStatus: pending_review` for the admin. Ongoing and completed
  rentals must go through the return flow instead. The bundled
  `firestore.rules` let a customer flip only the vehicle `status` back to
  `available`; deploy them with `firebase deploy --only firestore:rules`.
- Booking lifecycle: `pending_payment → awaiting_payment_verification →
  confirmed → active → completed`.

## Tests

```bash
flutter analyze
flutter test
```

The admin web portals have their own `analyze`/`test` commands inside
`admin_web/` and `super_admin_web/`.
