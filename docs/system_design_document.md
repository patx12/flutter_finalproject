# OrangeCrush Car Rental System
## System Design Document

**Version:** 1.0  
**Date:** May 24, 2026  
**Document Type:** System Design & Technical Documentation

---

# Table of Contents

1. [Task Analysis](#1-task-analysis)  
2. [Wireframes (UI Design)](#2-wireframes-ui-design)  
3. [Firestore Database Design](#3-firestore-database-design)  
4. [REST API Integration](#4-rest-api-integration)  
5. [Data Flow & System Explanation](#5-data-flow--system-explanation)  

---

# 1. Task Analysis

## 1.1 System Overview

OrangeCrush is a multi-platform car rental management system composed of two applications:

- **OrangeCrush Mobile App** — A Flutter-based mobile application for customers to browse vehicles, place bookings, upload payments, and track rental milestones.
- **OrangeCrush Admin Web Portal** — A Flutter Web application for administrators and staff to manage the fleet, approve bookings, verify customers, handle payments, and review activity logs.

---

## 1.2 Key User Roles

| Role | Platform | Responsibilities |
|------|----------|-----------------|
| **Customer** | Mobile App (Android/iOS) | Register, browse fleet, submit KYC, create bookings, upload GCash payments, track booking status |
| **Admin** | Web Portal | Approve/reject bookings, verify KYC documents, manage vehicle inventory, audit logs, manage staff |
| **Staff** | Web Portal | View bookings, perform vehicle inspections (pickup and return), update booking milestones |
| **Super Admin** | Super Admin Web | Manage tenants (rental businesses), oversee the entire platform |

---

## 1.3 Major User Tasks

### Customer Tasks

#### Task 1: Account Registration
1. Customer opens the mobile app and taps **Register**.
2. Customer enters first name, last name, email, phone, and password.
3. System creates a Firebase Auth account and a corresponding Firestore document in `users/{uid}` with `kycStatus: "unverified"`.
4. Customer is redirected to the Login screen.

#### Task 2: KYC Verification Submission
1. Customer navigates to **Profile** tab.
2. Customer taps **Submit KYC**.
3. Customer enters their driver's license number, selects the expiry date, and uploads a photo of the license.
4. The system converts the image to Base64 and updates the Firestore `users/{uid}` document with `kycStatus: "pending"`.
5. Admin reviews and approves or rejects the KYC submission.

#### Task 3: Browsing & Booking a Vehicle
1. Customer navigates to the **Home/Dashboard** tab.
2. Customer selects rental dates (pickup and return).
3. Customer browses available vehicles filtered by type (Sedan, SUV, Pickup, MPV, Crossover).
4. Customer taps on a vehicle to view details and pricing.
5. Customer taps **Book Now** — the system checks that the user's `kycStatus` is `"verified"`.
6. If verified, the system creates a booking document in Firestore with `status: "pending_payment"`.
7. Customer receives a 10-minute window to submit payment.

#### Task 4: Payment Submission
1. After booking, customer is directed to the payment screen.
2. Customer enters GCash reference number, account name, and uploads a screenshot of the receipt.
3. On submission, the receipt is encoded as Base64 and stored in the booking's `payments` array in Firestore.
4. Booking status updates to `"awaiting_approval"`.
5. Customer can monitor the status in the **My Bookings** tab.

#### Task 5: Tracking Rental Milestones
1. Customer navigates to the **My Bookings** tab.
2. Customer taps an active booking to open the **Milestone Tracker**.
3. The tracker displays a step-by-step pipeline: Pending Payment → Awaiting Approval → Confirmed → Active → Completed.
4. Each step highlights when it is the current status.
5. Customer receives in-app notifications for status changes (e.g., booking confirmed, booking cancelled).

---

### Admin Tasks

#### Task 6: Approving/Rejecting a Booking
1. Admin logs in to the Web Portal.
2. Admin navigates to the **Bookings** module.
3. Admin views pending bookings in the table and clicks on a booking to open the detail dialog.
4. Admin reviews the customer's payment receipt image.
5. Admin clicks **Approve** (status → `"confirmed"`) or **Reject** (status → `"cancelled"`) with an optional note.
6. System logs the action in `audit_logs`.

#### Task 7: KYC Verification
1. Admin navigates to **User Management → Customers** tab.
2. Admin finds a customer with `kycStatus: "pending"`.
3. Admin opens the KYC dialog, views the uploaded license image, and enters the license expiry date.
4. Admin clicks **Verify** to set `kycStatus: "verified"` or **Reject** to set it back to `"unverified"`.
5. System logs the action.

#### Task 8: Fleet (Inventory) Management
1. Admin navigates to the **Inventory** module.
2. Admin views the list of all registered vehicles.
3. Admin clicks **Add Vehicle** to open the form dialog and fills in: name, brand, type, transmission, fuel type, capacity, price per day, odometer, status, and uploads a vehicle photo.
4. Admin saves; the vehicle is written to the `vehicles` Firestore collection.
5. Admin can **Edit** or mark a vehicle as **Unavailable** from the same screen.

#### Task 9: Pickup & Return Inspection
1. When a confirmed booking's pickup date arrives, the Admin/Staff navigates to the booking detail.
2. Staff clicks **Pickup Inspection** and records the odometer reading, fuel level, and any notes.
3. Booking status updates to `"active"`.
4. On the rental end date, Staff performs a **Return Inspection** and records the final odometer and fuel level.
5. Booking status updates to `"completed"`.

---

## 1.4 Step-by-Step User → System Workflows

### Workflow A: Complete Customer Rental Lifecycle

```
Customer                       Mobile App                    Firestore                     Admin Portal
   |                               |                              |                              |
   |-- Register with email ------> |                              |                              |
   |                               |-- Create Auth user ---------->|                              |
   |                               |-- Write users/{uid} -------->|                              |
   |                               |   kycStatus: "unverified"    |                              |
   |                               |                              |                              |
   |-- Submit KYC -------------->  |                              |                              |
   |   (license + photo)           |-- Update users/{uid} ------> |                              |
   |                               |   kycStatus: "pending"       |                              |
   |                               |                              |<-- Admin reviews KYC --------|
   |                               |                              |<-- kycStatus: "verified" ----|
   |                               |                              |                              |
   |-- Browse vehicles ----------> |-- Read vehicles collection ->|                              |
   |-- Select dates + book ------> |-- Verify kycStatus --------> |                              |
   |                               |-- Write bookings/{id} ------> |                              |
   |                               |   status: "pending_payment"  |                              |
   |                               |                              |                              |
   |-- Upload GCash receipt -----> |-- Update bookings/{id} -----> |                              |
   |                               |   status: "awaiting_approval" |                              |
   |                               |   payments: [...]            |                              |
   |                               |                              |<-- Admin approves payment ----|
   |                               |                              |<-- status: "confirmed" -------|
   |<-- In-app notification -----  |<-- Stream update ----------- |                              |
   |    (Booking confirmed)        |                              |                              |
   |-- View milestone tracker ----> |-- Stream bookings/{id} ----> |                              |
   |                               |                              |<-- Pickup Inspection ---------|
   |                               |                              |<-- status: "active" ----------|
   |                               |                              |<-- Return Inspection ---------|
   |                               |                              |<-- status: "completed" -------|
```

---

# 2. Wireframes (UI Design)

## 2.1 Mobile App Screens

The mobile app uses a bottom navigation bar with four main tabs: **Home**, **Bookings**, **Payments**, and **Profile**.

![Mobile App Wireframes](./images/mobile_wireframes.png)

---

### Screen 1: Login Screen

**Purpose:** Authenticate existing customers.

| Component | Description |
|-----------|-------------|
| Logo/Brand Icon | Centered at top |
| Email Text Field | User enters registered email |
| Password Text Field | Masked input |
| Remember Me Checkbox | Persist session via `SharedPreferences` |
| Login Button | Triggers Firebase Auth sign-in |
| Register Link | Navigates to registration screen |

**Navigation:** On success → Main Navigation Screen (Dashboard Tab)

---

### Screen 2: Register Screen

**Purpose:** Create a new customer account.

| Component | Description |
|-----------|-------------|
| First Name, Last Name fields | Required text inputs |
| Email field | Validated email format |
| Phone Number field | Philippine number format |
| Password + Confirm Password | Minimum 8 characters, match validation |
| Register Button | Creates Firebase Auth + Firestore user document |

**Navigation:** On success → Login Screen

---

### Screen 3: Dashboard / Home Tab

**Purpose:** Browse the vehicle fleet and initiate a booking.

| Component | Description |
|-----------|-------------|
| Date Picker Row | Pickup date and return date selectors |
| Filter Pills | Horizontal scrollable: All, Sedan, SUV, Pickup, MPV, Crossover |
| Vehicle Cards (ListView) | Each card: vehicle image, name, type, capacity, price/day, Book Now button |
| Notifications Icon | Top right, shows unread notification count badge |

**Navigation:** Tap **Book Now** → Booking Confirmation screen (if KYC verified)

---

### Screen 4: Booking Milestone Tracker

**Purpose:** Show the current status and progress of a booking.

| Component | Description |
|-----------|-------------|
| Vehicle Image & Name | Confirmation of which vehicle was booked |
| Pickup / Return Dates | Date summary row |
| Total Amount & Paid Amount | Financial summary |
| Milestone Steps | Horizontal/vertical stepper: Pending Payment → Awaiting Approval → Confirmed → Active → Completed |
| Payment Upload Section | Visible when status is `pending_payment`; input fields for GCash reference, account name, receipt photo |
| Cancellation Reason | Shown if status is `cancelled`, with admin notes |

---

### Screen 5: Transactions / Payments Tab

**Purpose:** List all payment records submitted by the customer.

| Component | Description |
|-----------|-------------|
| Payment Cards | Each card: booking reference, date, amount, GCash ref, status badge (Pending / Verified) |
| Tap to View | Opens detail of the corresponding booking |

---

### Screen 6: Profile Tab

**Purpose:** Manage personal information and KYC.

| Component | Description |
|-----------|-------------|
| Avatar Placeholder | Initials circle |
| Full Name & Email | Displayed from Firestore user document |
| KYC Status Badge | Unverified / Pending / Verified / Expired |
| Submit KYC Button | Visible if `kycStatus` is `unverified` or `expired` |
| KYC Form | License number input, expiry date picker, image upload |
| Change Password | Opens password change dialog |
| Logout Button | Signs out of Firebase Auth |

---

## 2.2 Admin Web Portal Screens

The admin portal uses a persistent left sidebar for navigation across all modules.

![Admin Web Portal Wireframes](./images/admin_wireframes.png)

---

### Screen A: Admin Login

| Component | Description |
|-----------|-------------|
| Centered card layout | Brand logo at top |
| Email field | Admin email |
| Password field | Masked |
| Login button | Firebase Auth sign-in |

---

### Screen B: Admin Dashboard

| Component | Description |
|-----------|-------------|
| Quick Action Pills | Awaiting Approval, Verify Payments, Awaiting KYC, Returns Due Today |
| Stat Cards (4 per row) | Total Revenue, Revenue This Month, Total Vehicles, Available Vehicles, Total Customers, Active Bookings, Pending Verification, Cancelled This Month |
| Revenue Bar Chart | Last 6 months revenue visualization |
| Booking Status Donut Chart | Breakdown: Completed, Ongoing, Cancelled |
| Top 5 Vehicles Bar Chart | Most-booked vehicles |
| Recent Activity Table | Live stream of audit log actions (Time, Admin ID, Action) |

---

### Screen C: Booking Management

| Component | Description |
|-----------|-------------|
| Status Filter Tabs | All, Pending Payment, Awaiting Approval, Confirmed, Active, Completed, Cancelled |
| Bookings Table | Columns: Customer, Vehicle, Dates, Amount, Balance, Status, Actions |
| Booking Detail Dialog | Payment receipt viewer, payment records list, Approve/Reject/Add Payment buttons, Pickup/Return Inspection buttons |

---

### Screen D: User Management

| Component | Description |
|-----------|-------------|
| Tabs | Customers / Staff |
| Customers Table | Name, Email, Phone, KYC Status, Actions (View KYC, Suspend) |
| KYC Dialog | License image preview, license number, expiry date input, Verify / Reject buttons |
| Staff Tab | Staff accounts table with Add Staff button |
| Add Staff Dialog | Email, password, role (Admin / Staff) |

---

### Screen E: Inventory (Fleet Management)

| Component | Description |
|-----------|-------------|
| Vehicle Table | Image thumbnail, Name, Brand, Type, Capacity, Price/Day, Status, Actions |
| Add/Edit Dialog | Full vehicle form with image upload |
| Return Inspection Form | Odometer, fuel level, condition notes |

---

### Screen F: Audit Logs

| Component | Description |
|-----------|-------------|
| Filter Controls | Filter by date range and action type |
| Logs Table | Timestamp, Admin ID, Action description |

---

### Navigation Flow Diagram

```
[ Admin Login ] 
       |
       v
[ Admin Dashboard ]
       |
  _____|______________________________________________________
  |          |           |          |          |             |
  v          v           v          v          v             v
[Bookings] [Payments] [Inventory] [Users]  [Audit Logs] [Settings]
  |                      |          |
  |                      |          |
[Booking               [Add/Edit  [KYC
 Detail                 Vehicle]   Dialog]
 Dialog]
  |
[Pickup /
 Return
 Inspection]
```

---

# 3. Firestore Database Design

## 3.1 Overview

The application uses **Cloud Firestore** (Firebase's NoSQL document database) as the primary data store. Data is structured into top-level collections with nested sub-documents where appropriate.

![Firestore Database Schema](./images/database_diagram.png)

---

## 3.2 Collection: `users`

**Purpose:** Stores customer profile data, KYC verification status, and authentication metadata.

**Document ID:** Firebase Auth UID (`uid`)

### Document Structure

```json
{
  "uid": "xY93kZpqR...",
  "firstName": "Maria",
  "lastName": "Santos",
  "email": "maria.santos@email.com",
  "phone": "09171234567",
  "kycStatus": "verified",
  "licenseNumber": "N01-23-456789",
  "licenseImageBase64": "data:image/jpeg;base64,...",
  "licenseExpiryDate": "2027-06-15T00:00:00.000",
  "kycSubmittedAt": "2026-04-10T14:23:00.000Z",
  "kycApprovedAt": "2026-04-11T09:00:00.000Z",
  "tenantId": "tenant_abc123",
  "createdAt": "2026-04-01T08:00:00.000Z"
}
```

### Field Descriptions

| Field | Type | Description |
|-------|------|-------------|
| `uid` | String | Firebase Auth user ID |
| `firstName` / `lastName` | String | Customer full name |
| `email` | String | Login email address |
| `phone` | String | Contact number |
| `kycStatus` | String (enum) | `unverified`, `pending`, `verified`, `expired` |
| `licenseNumber` | String | Official driver's license number |
| `licenseImageBase64` | String | Base64-encoded image of the license |
| `licenseExpiryDate` | String (ISO 8601) | License expiration date |
| `tenantId` | String | Multi-tenant identifier |
| `createdAt` | Timestamp | Account creation timestamp |

### CRUD Operations

- **Create:** Called during `register()` — `_db.collection('users').doc(uid).set({...})`
- **Read:** Called during login and profile load — `_db.collection('users').doc(uid).get()`
- **Update:** Called during KYC submission and admin verification — `.update({...})` or `.set({...}, SetOptions(merge: true))`
- **Delete:** Not implemented in the current version (accounts are suspended, not deleted)

---

## 3.3 Collection: `vehicles`

**Purpose:** Master catalog of all vehicles available for rental.

**Document ID:** Auto-generated Firestore ID

### Document Structure

```json
{
  "name": "Toyota Vios",
  "brand": "Toyota",
  "type": "Sedan",
  "transmission": "Automatic",
  "fuel": "Gasoline",
  "capacity": 5,
  "pricePerDay": 1500.00,
  "imageUrl": "data:image/jpeg;base64,...",
  "odometer": 12000,
  "status": "available",
  "tenantId": "tenant_abc123"
}
```

### Field Descriptions

| Field | Type | Description |
|-------|------|-------------|
| `name` | String | Vehicle display name |
| `brand` | String | Manufacturer brand |
| `type` | String | Sedan, SUV, Pickup Truck, MPV, Crossover |
| `transmission` | String | Automatic or Manual |
| `fuel` | String | Gasoline or Diesel |
| `capacity` | Integer | Passenger capacity |
| `pricePerDay` | Double | Daily rental rate in PHP |
| `imageUrl` | String | Base64-encoded vehicle photo or network URL |
| `odometer` | Integer | Current odometer reading in kilometers |
| `status` | String | `available`, `rented`, `maintenance`, `unavailable` |
| `tenantId` | String | Owning tenant (rental business) |

### CRUD Operations

- **Create:** Admin clicks "Add Vehicle" — `_db.collection('vehicles').add({...})`
- **Read:** Mobile app fetches available vehicles — `_db.collection('vehicles').where('status', isEqualTo: 'available').get()`
- **Update:** Admin edits details or changes status — `_db.collection('vehicles').doc(id).update({...})`
- **Delete:** Admin can remove a vehicle from inventory — `_db.collection('vehicles').doc(id).delete()`

---

## 3.4 Collection: `bookings`

**Purpose:** Tracks all rental booking records, including payment history and vehicle inspection data.

**Document ID:** Auto-generated Firestore ID

### Document Structure

```json
{
  "userId": "xY93kZpqR...",
  "customerName": "Maria Santos",
  "vehicleId": "abc123xyz",
  "vehicleName": "Toyota Vios",
  "vehicle": { ... },
  "pickupDate": "2026-05-25",
  "returnDate": "2026-05-28",
  "totalAmount": 4500.00,
  "paidAmount": 4500.00,
  "securityDeposit": 5000.00,
  "securityDepositStatus": "pending",
  "status": "confirmed",
  "payments": [
    {
      "date": "2026-05-24T20:30:00.000Z",
      "method": "GCash",
      "amount": 4500.00,
      "referenceNumber": "GC-20260524-001",
      "accountName": "Maria Santos",
      "receiptUrl": "data:image/jpeg;base64,...",
      "status": "verified"
    }
  ],
  "inspections": [
    {
      "type": "pickup",
      "date": "2026-05-25T08:00:00.000Z",
      "odometer": 12000,
      "fuel": 8,
      "notes": "No visible damage at pickup."
    }
  ],
  "cancellationReason": null,
  "notes": "Admin note: Payment confirmed via GCash.",
  "createdAt": "2026-05-24T20:10:00.000Z"
}
```

### Booking Status Lifecycle

```
pending_payment → awaiting_approval → confirmed → active → completed
                                   ↘ cancelled
```

| Status | Meaning |
|--------|---------|
| `pending_payment` | Booking created; customer must upload payment within 10 minutes |
| `awaiting_approval` | Payment receipt submitted; admin must verify |
| `confirmed` | Admin approved the payment |
| `active` | Pickup inspection completed; vehicle is on rent |
| `completed` | Return inspection done; rental ended |
| `cancelled` | Admin rejected or customer did not pay in time |

### CRUD Operations

- **Create:** Customer completes booking — `_db.collection('bookings').add({...})`
- **Read:** Customer fetches own bookings — `.where('userId', isEqualTo: uid).orderBy('pickupDate', descending: true).get()`
- **Update:** Customer submits payment — `.update({'status': 'awaiting_approval', 'payments': FieldValue.arrayUnion([...])})` / Admin approves — `.update({'status': 'confirmed'})`
- **Real-time:** Admin dashboard uses `.snapshots()` stream for live booking updates

---

## 3.5 Collection: `audit_logs`

**Purpose:** Immutable record of all admin and system actions for security and accountability.

**Document ID:** Auto-generated Firestore ID

### Document Structure

```json
{
  "adminId": "admin@orangecrush.com",
  "action": "Approved KYC for user: Maria Santos",
  "targetId": "xY93kZpqR...",
  "targetType": "user",
  "timestamp": "2026-05-24T09:00:00.000Z"
}
```

### Field Descriptions

| Field | Type | Description |
|-------|------|-------------|
| `adminId` | String | Email or UID of the admin who performed the action |
| `action` | String | Human-readable description of the action |
| `targetId` | String | ID of the affected document (user, booking, vehicle) |
| `targetType` | String | `user`, `booking`, `vehicle` |
| `timestamp` | Timestamp | Server-side timestamp of when the action occurred |

### CRUD Operations

- **Create:** Automatically written after every admin action (approve/reject/update)
- **Read:** Admin Audit Logs screen — `.collection('audit_logs').orderBy('timestamp', descending: true).get()`
- **Update / Delete:** Not allowed — logs are append-only for integrity

---

## 3.6 Firestore Security Rules (Conceptual)

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    // Users can read/write only their own profile
    match /users/{userId} {
      allow read, update: if request.auth.uid == userId;
      allow create: if request.auth != null;
    }

    // Vehicles are readable by all authenticated users
    match /vehicles/{vehicleId} {
      allow read: if request.auth != null;
      allow write: if isAdmin();
    }

    // Bookings are readable by owner or admin
    match /bookings/{bookingId} {
      allow read: if request.auth.uid == resource.data.userId || isAdmin();
      allow create: if request.auth != null;
      allow update: if request.auth.uid == resource.data.userId || isAdmin();
    }

    // Audit logs — admin write-only + admin read
    match /audit_logs/{logId} {
      allow read, write: if isAdmin();
    }

    function isAdmin() {
      return get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role in ['admin', 'staff'];
    }
  }
}
```

---

# 4. REST API Integration

## 4.1 Overview

The OrangeCrush system primarily interacts with **Firebase's REST-equivalent SDKs** (Firestore, Firebase Auth, Firebase Storage). In addition, the application integrates with external services for payment processing and notification delivery.

The primary external API integration is the **Firebase REST API** (used internally by the Flutter SDK), supplemented by conceptual integration with the **GCash Payment Verification API** for future automated payment reconciliation.

---

## 4.2 Firebase Authentication REST API

The Firebase Auth SDK abstracts the following REST endpoints internally:

### Endpoint 1: Sign In with Email and Password

**Method:** `POST`  
**Endpoint:** `https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key={API_KEY}`

**Request Body:**
```json
{
  "email": "customer@email.com",
  "password": "SecurePassword123",
  "returnSecureToken": true
}
```

**Success Response:**
```json
{
  "idToken": "eyJhbGciOiJSUzI1Ni...",
  "email": "customer@email.com",
  "refreshToken": "AEu4IL1...",
  "expiresIn": "3600",
  "localId": "xY93kZpqR...",
  "registered": true
}
```

**Usage in App:** The `idToken` is automatically managed by the Firebase Auth SDK and is attached to all Firestore and Storage requests as a Bearer token.

---

### Endpoint 2: Create New User (Register)

**Method:** `POST`  
**Endpoint:** `https://identitytoolkit.googleapis.com/v1/accounts:signUp?key={API_KEY}`

**Request Body:**
```json
{
  "email": "newcustomer@email.com",
  "password": "SecurePassword123",
  "returnSecureToken": true
}
```

**Success Response:**
```json
{
  "idToken": "eyJhbGciOiJSUzI1Ni...",
  "email": "newcustomer@email.com",
  "refreshToken": "AEu4IL1...",
  "expiresIn": "3600",
  "localId": "newUserUID"
}
```

---

## 4.3 Cloud Firestore REST API

The Firestore SDK internally maps to REST endpoints in the format:

**Base URL:** `https://firestore.googleapis.com/v1/projects/{PROJECT_ID}/databases/(default)/documents/`

### Endpoint 3: Create a Booking Document

**Method:** `POST`  
**Endpoint:** `.../documents/bookings`  
**Headers:** `Authorization: Bearer {idToken}`

**Request Body (Flutter SDK equivalent):**
```dart
_db.collection('bookings').add({
  'userId': 'xY93kZpqR...',
  'vehicleId': 'vehicle001',
  'vehicleName': 'Toyota Vios',
  'pickupDate': '2026-05-25',
  'returnDate': '2026-05-28',
  'totalAmount': 4500.00,
  'status': 'pending_payment',
  'payments': [],
  'inspections': [],
  'createdAt': FieldValue.serverTimestamp(),
});
```

**REST Equivalent Request Body:**
```json
{
  "fields": {
    "userId": {"stringValue": "xY93kZpqR..."},
    "vehicleId": {"stringValue": "vehicle001"},
    "vehicleName": {"stringValue": "Toyota Vios"},
    "pickupDate": {"stringValue": "2026-05-25"},
    "returnDate": {"stringValue": "2026-05-28"},
    "totalAmount": {"doubleValue": 4500.00},
    "status": {"stringValue": "pending_payment"},
    "payments": {"arrayValue": {"values": []}},
    "createdAt": {"timestampValue": "2026-05-24T20:10:00Z"}
  }
}
```

**Success Response:**
```json
{
  "name": "projects/orange-crush/databases/(default)/documents/bookings/KJa82mNxP...",
  "fields": { ... },
  "createTime": "2026-05-24T20:10:05.123Z",
  "updateTime": "2026-05-24T20:10:05.123Z"
}
```

---

### Endpoint 4: Query Bookings for a Specific User

**Method:** `POST`  
**Endpoint:** `.../documents:runQuery`  
**Headers:** `Authorization: Bearer {idToken}`

**Request Body:**
```json
{
  "structuredQuery": {
    "from": [{"collectionId": "bookings"}],
    "where": {
      "fieldFilter": {
        "field": {"fieldPath": "userId"},
        "op": "EQUAL",
        "value": {"stringValue": "xY93kZpqR..."}
      }
    },
    "orderBy": [
      {
        "field": {"fieldPath": "pickupDate"},
        "direction": "DESCENDING"
      }
    ]
  }
}
```

**Success Response:**
```json
[
  {
    "document": {
      "name": "projects/orange-crush/databases/(default)/documents/bookings/KJa82mNxP...",
      "fields": {
        "status": {"stringValue": "confirmed"},
        "vehicleName": {"stringValue": "Toyota Vios"},
        "totalAmount": {"doubleValue": 4500.00},
        "pickupDate": {"stringValue": "2026-05-25"}
      }
    }
  }
]
```

---

### Endpoint 5: Update Booking Status (Submit Payment)

**Method:** `PATCH`  
**Endpoint:** `.../documents/bookings/{bookingId}?updateMask.fieldPaths=status&updateMask.fieldPaths=payments`

**Flutter SDK Equivalent:**
```dart
_db.collection('bookings').doc(bookingId).update({
  'status': 'awaiting_approval',
  'payments': FieldValue.arrayUnion([paymentMap]),
});
```

**Request Body:**
```json
{
  "fields": {
    "status": {"stringValue": "awaiting_approval"},
    "payments": {
      "arrayValue": {
        "values": [
          {
            "mapValue": {
              "fields": {
                "date": {"stringValue": "2026-05-24T20:30:00.000Z"},
                "method": {"stringValue": "GCash"},
                "amount": {"doubleValue": 4500.00},
                "referenceNumber": {"stringValue": "GC-20260524-001"},
                "accountName": {"stringValue": "Maria Santos"},
                "receiptUrl": {"stringValue": "data:image/jpeg;base64,..."},
                "status": {"stringValue": "pending"}
              }
            }
          }
        ]
      }
    }
  }
}
```

**Success Response:** `200 OK` with the updated document fields.

---

## 4.4 How API Data is Used in the App

| API Operation | Flutter Location | App Effect |
|---------------|-----------------|------------|
| `signInWithPassword` | `AuthRepository.login()` | Authenticates user, enables access to protected screens |
| `signUp` | `AuthRepository.register()` | Creates account + writes Firestore user document |
| Firestore `get` users/{uid} | `AuthRepository.fetchProfile()` | Populates Profile tab with user data and KYC status |
| Firestore `get` vehicles | `CarRepository.fetchVehicles()` | Populates Dashboard with available vehicles |
| Firestore `add` bookings | `BookingRepository.createBooking()` | Creates new rental record, triggers payment deadline timer |
| Firestore `update` bookings | `BookingRepository.submitPayment()` | Updates booking with receipt, triggers admin notification |
| Firestore `snapshots()` stream | Admin `DashboardScreen` | Real-time live update of activities and stats |
| Firestore `set` users KYC fields | `AuthRepository.submitKyc()` | Updates KYC status visible in Profile and enforced in booking |

---

# 5. Data Flow & System Explanation

## 5.1 System Architecture Overview

![Data Flow Diagram](./images/dataflow_diagram.png)

The OrangeCrush system follows a **three-tier architecture**:

1. **Presentation Layer:** Flutter Mobile App (customer) + Flutter Web App (admin)
2. **Business Logic Layer:** Dart/Flutter BLoC state management + Repository pattern
3. **Data Layer:** Firebase Cloud Firestore (database) + Firebase Auth (authentication) + Firebase Storage / Base64 encoding (file storage)

---

## 5.2 Data Flow: User Registration & Login

```
[User Input]  →  [AuthRepository.register()]  →  [Firebase Auth SDK]
                                                         ↓
                                               [Firebase REST API]
                                               POST /accounts:signUp
                                                         ↓
                                               [Auth: Creates UID]
                                                         ↓
                                    [Firestore: users.doc(uid).set({...})]
                                                         ↓
                                               [Profile stored in Firestore]
                                                         ↓
                              [Mobile UI: Navigates to Dashboard, loads profile]
```

---

## 5.3 Data Flow: Booking Creation & Payment

```
[Customer selects vehicle + dates]
         ↓
[App checks: users/{uid}.kycStatus == "verified"]
   ↙ Not verified           ↘ Verified
[Show KYC warning]    [BookingRepository.createBooking()]
                               ↓
                   [Firestore: bookings.add({status: "pending_payment"})]
                               ↓
                   [UI: Shows payment form with 10-minute timer]
                               ↓
                   [Customer uploads GCash receipt]
                               ↓
                   [Receipt image → Base64 encoding]
                               ↓
                   [BookingRepository.submitPayment()]
                               ↓
                   [Firestore: bookings.update({
                     status: "awaiting_approval",
                     payments: FieldValue.arrayUnion([paymentRecord])
                   })]
                               ↓
                   [Admin Portal: StreamBuilder receives update]
                               ↓
                   [Admin Portal: Booking appears in "Awaiting Approval" list]
```

---

## 5.4 Data Flow: Admin Approval

```
[Admin clicks "Approve" in Booking Detail Dialog]
         ↓
[Admin Portal: Firestore update]
  bookings/{id}: {
    status: "confirmed",
    notes: "Payment verified"
  }
         ↓
[Firestore: audit_logs.add({
  adminId: "admin@orangecrush.com",
  action: "Approved booking KJa82mNxP...",
  timestamp: serverTimestamp()
})]
         ↓
[Mobile App: StreamBuilder listening to bookings/{id}]
         ↓
[Mobile UI: Status updates to "Confirmed" in Milestone Tracker]
         ↓
[App: Renders in-app notification for customer]
```

---

## 5.5 Data Flow: Real-Time Updates

The Admin Web Portal and the Customer Mobile App both use **Firestore real-time streams** (`snapshots()`) to receive live updates without polling:

```dart
// Admin Dashboard — live activity feed
firestoreService.getActivityStream()  // StreamBuilder<List<Map>>
  → .collection('audit_logs').orderBy('timestamp').snapshots()

// Customer Booking Tracker — live status update
_db.collection('bookings').doc(bookingId).snapshots()
  → Automatically rebuilds UI on every server-side update
```

---

## 5.6 Error Handling & Validation

### Client-Side Validation (Mobile App)

| Screen | Validation Rule |
|--------|----------------|
| Register | Email format check, password minimum 8 characters, password confirmation match |
| Login | Empty field check before submission |
| Booking | Pickup date must be before return date; date cannot be in the past |
| KYC Submission | License number required; expiry date must be in the future; image required |
| Payment | Reference number required; amount must be non-zero; receipt image required |

### Server-Side / Repository-Level Error Handling

All repository methods are wrapped in `try-catch` blocks:

```dart
Future<bool> login(String email, String password) async {
  try {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
    return true;
  } on FirebaseAuthException catch (e) {
    // e.code: 'user-not-found', 'wrong-password', 'network-request-failed', etc.
    print('FirebaseAuth login error: ${e.code} - ${e.message}');
    return false;
  } catch (e) {
    print('Login error: $e');
    return false;
  }
}
```

### Common Error Codes and Handling

| Error | Source | Handling |
|-------|--------|---------|
| `user-not-found` | Firebase Auth | Show "Email not found" message |
| `wrong-password` | Firebase Auth | Show "Incorrect password" message |
| `email-already-in-use` | Firebase Auth | Show "Email already registered" message |
| `network-request-failed` | Firebase Auth/Firestore | Show "No internet connection" message |
| Firestore permission denied | Firestore Security Rules | Show "Access denied" and log out if needed |
| KYC not verified | App logic | Prevent booking creation, redirect to KYC form |
| Expired KYC | App logic (login check) | Set `kycStatus: "expired"`, block bookings, prompt re-verification |

---

## 5.7 KYC Expiration Enforcement Flow

The system automatically checks for expired licenses during login:

```
[User Login (Firebase Auth success)]
         ↓
[Fetch users/{uid} from Firestore]
         ↓
[Check: licenseExpiryDate < DateTime.now()]
   ↙ Expired                     ↘ Not Expired
[Update kycStatus: "expired"]   [Proceed normally]
[Write audit log note]
         ↓
[Mobile UI: Shows KYC Expired warning]
[Booking creation blocked until re-verified]
```

---

## 5.8 Multi-Tenant Data Isolation

The system supports multiple rental businesses (tenants) on a single platform. Data isolation is achieved through a `tenantId` field on all major documents:

```dart
// All queries are scoped to the current tenant
_db.collection('vehicles')
   .where('tenantId', isEqualTo: currentTenantId)
   .get()

_db.collection('bookings')
   .where('tenantId', isEqualTo: currentTenantId)
   .where('userId', isEqualTo: uid)
   .get()
```

This ensures that:
- Admins of **Tenant A** cannot see vehicles or bookings of **Tenant B**
- Customer mobile apps dynamically load the branding (logo, colors) of the specific tenant they are registered under

---

*End of Document*
