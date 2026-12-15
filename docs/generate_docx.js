const {
  Document, Packer, Paragraph, TextRun, HeadingLevel,
  Table, TableRow, TableCell, WidthType, BorderStyle,
  AlignmentType, ImageRun, PageBreak, ShadingType,
  convertInchesToTwip, ExternalHyperlink
} = require("docx");
const fs = require("fs");
const path = require("path");

const IMAGES_DIR = path.join(__dirname, "images");

function loadImage(filename) {
  const p = path.join(IMAGES_DIR, filename);
  if (fs.existsSync(p)) return fs.readFileSync(p);
  return null;
}

// ─── Helpers ────────────────────────────────────────────────────────────────

function heading(text, level) {
  const lvlMap = {
    1: HeadingLevel.HEADING_1,
    2: HeadingLevel.HEADING_2,
    3: HeadingLevel.HEADING_3,
    4: HeadingLevel.HEADING_4,
  };
  return new Paragraph({
    text,
    heading: lvlMap[level] || HeadingLevel.HEADING_2,
    spacing: { before: 300, after: 120 },
  });
}

function para(text, opts = {}) {
  return new Paragraph({
    children: [new TextRun({ text, size: 22, font: "Calibri", ...opts })],
    spacing: { after: 100 },
  });
}

function bold(text) {
  return new TextRun({ text, bold: true, size: 22, font: "Calibri" });
}

function bullet(text, level = 0) {
  return new Paragraph({
    children: [new TextRun({ text, size: 22, font: "Calibri" })],
    bullet: { level },
    spacing: { after: 60 },
  });
}

function code(text) {
  return new Paragraph({
    children: [new TextRun({ text, font: "Courier New", size: 18 })],
    spacing: { after: 40 },
    indent: { left: convertInchesToTwip(0.4) },
    shading: { type: ShadingType.SOLID, color: "F0F0F0" },
  });
}

function codeBlock(lines) {
  return lines.map(l => code(l));
}

function hr() {
  return new Paragraph({
    children: [new TextRun({ text: "─".repeat(80), size: 18, color: "AAAAAA", font: "Calibri" })],
    spacing: { before: 160, after: 160 },
  });
}

function pageBreak() {
  return new Paragraph({ children: [new PageBreak()] });
}

function image(filename, width = 600, height = 380) {
  const data = loadImage(filename);
  if (!data) return para(`[Image: ${filename} not found]`, { italics: true, color: "888888" });
  return new Paragraph({
    children: [
      new ImageRun({
        data,
        transformation: { width, height },
        type: filename.endsWith(".png") ? "png" : "jpg",
      }),
    ],
    alignment: AlignmentType.CENTER,
    spacing: { before: 160, after: 160 },
  });
}

function makeTable(headers, rows) {
  const headerCells = headers.map(h =>
    new TableCell({
      children: [new Paragraph({ children: [bold(h)], spacing: { after: 60 } })],
      shading: { type: ShadingType.SOLID, color: "E8E8E8" },
      margins: { top: 80, bottom: 80, left: 120, right: 120 },
    })
  );

  const dataRows = rows.map(row =>
    new TableRow({
      children: row.map(cell =>
        new TableCell({
          children: [new Paragraph({ children: [new TextRun({ text: cell, size: 20, font: "Calibri" })], spacing: { after: 40 } })],
          margins: { top: 60, bottom: 60, left: 120, right: 120 },
        })
      ),
    })
  );

  return new Table({
    rows: [new TableRow({ children: headerCells }), ...dataRows],
    width: { size: 100, type: WidthType.PERCENTAGE },
    margins: { top: 80, bottom: 80 },
  });
}

function tableSpacer() {
  return new Paragraph({ spacing: { after: 160 } });
}

// ─── Document Sections ───────────────────────────────────────────────────────

function coverPage() {
  return [
    new Paragraph({ spacing: { before: 1440 } }),
    new Paragraph({
      children: [new TextRun({ text: "OrangeCrush Car Rental System", bold: true, size: 56, font: "Calibri" })],
      alignment: AlignmentType.CENTER,
      spacing: { after: 240 },
    }),
    new Paragraph({
      children: [new TextRun({ text: "System Design Document", size: 36, font: "Calibri", color: "444444" })],
      alignment: AlignmentType.CENTER,
      spacing: { after: 480 },
    }),
    new Paragraph({
      children: [new TextRun({ text: "Version: 1.0", size: 22, font: "Calibri" })],
      alignment: AlignmentType.CENTER,
      spacing: { after: 80 },
    }),
    new Paragraph({
      children: [new TextRun({ text: "Date: May 24, 2026", size: 22, font: "Calibri" })],
      alignment: AlignmentType.CENTER,
      spacing: { after: 80 },
    }),
    new Paragraph({
      children: [new TextRun({ text: "Document Type: System Design & Technical Documentation", size: 22, font: "Calibri" })],
      alignment: AlignmentType.CENTER,
      spacing: { after: 80 },
    }),
    pageBreak(),
  ];
}

function tocSection() {
  const items = [
    "1. Task Analysis",
    "2. Wireframes (UI Design)",
    "3. Firestore Database Design",
    "4. REST API Integration",
    "5. Data Flow & System Explanation",
  ];
  return [
    heading("Table of Contents", 1),
    ...items.map(i => bullet(i)),
    pageBreak(),
  ];
}

function section1() {
  return [
    heading("1. Task Analysis", 1),
    heading("1.1 System Overview", 2),
    para("OrangeCrush is a multi-platform car rental management system composed of two applications:"),
    bullet("OrangeCrush Mobile App — A Flutter-based mobile application for customers to browse vehicles, place bookings, upload payments, and track rental milestones."),
    bullet("OrangeCrush Admin Web Portal — A Flutter Web application for administrators and staff to manage the fleet, approve bookings, verify customers, handle payments, and review activity logs."),

    heading("1.2 Key User Roles", 2),
    makeTable(
      ["Role", "Platform", "Responsibilities"],
      [
        ["Customer", "Mobile App (Android/iOS)", "Register, browse fleet, submit KYC, create bookings, upload GCash payments, track booking status"],
        ["Admin", "Web Portal", "Approve/reject bookings, verify KYC documents, manage vehicle inventory, audit logs, manage staff"],
        ["Staff", "Web Portal", "View bookings, perform vehicle inspections (pickup and return), update booking milestones"],
        ["Super Admin", "Super Admin Web", "Manage tenants (rental businesses), oversee the entire platform"],
      ]
    ),
    tableSpacer(),

    heading("1.3 Major User Tasks", 2),

    heading("Task 1: Account Registration", 3),
    bullet("Customer opens the mobile app and taps Register.", 0),
    bullet("Customer enters first name, last name, email, phone, and password.", 0),
    bullet("System creates a Firebase Auth account and a Firestore document in users/{uid} with kycStatus: \"unverified\".", 0),
    bullet("Customer is redirected to the Login screen.", 0),

    heading("Task 2: KYC Verification Submission", 3),
    bullet("Customer navigates to the Profile tab.", 0),
    bullet("Customer taps Submit KYC.", 0),
    bullet("Customer enters their driver's license number, selects the expiry date, and uploads a photo.", 0),
    bullet("The system converts the image to Base64 and updates the Firestore users/{uid} document with kycStatus: \"pending\".", 0),
    bullet("Admin reviews and approves or rejects the KYC submission.", 0),

    heading("Task 3: Browsing & Booking a Vehicle", 3),
    bullet("Customer navigates to the Home/Dashboard tab.", 0),
    bullet("Customer selects rental dates (pickup and return).", 0),
    bullet("Customer browses available vehicles filtered by type (Sedan, SUV, Pickup, MPV, Crossover).", 0),
    bullet("Customer taps on a vehicle to view details and pricing.", 0),
    bullet("Customer taps Book Now — the system checks that the user's kycStatus is \"verified\".", 0),
    bullet("If verified, the system creates a booking document in Firestore with status: \"pending_payment\".", 0),
    bullet("Customer receives a 10-minute window to submit payment.", 0),

    heading("Task 4: Payment Submission", 3),
    bullet("After booking, customer is directed to the payment screen.", 0),
    bullet("Customer enters GCash reference number, account name, and uploads a screenshot of the receipt.", 0),
    bullet("On submission, the receipt is encoded as Base64 and stored in the booking's payments array in Firestore.", 0),
    bullet("Booking status updates to \"awaiting_approval\".", 0),
    bullet("Customer can monitor the status in the My Bookings tab.", 0),

    heading("Task 5: Tracking Rental Milestones", 3),
    bullet("Customer navigates to the My Bookings tab.", 0),
    bullet("Customer taps an active booking to open the Milestone Tracker.", 0),
    bullet("The tracker displays a step pipeline: Pending Payment → Awaiting Approval → Confirmed → Active → Completed.", 0),
    bullet("Customer receives in-app notifications for status changes (e.g., booking confirmed, booking cancelled).", 0),

    heading("Task 6: Approving/Rejecting a Booking (Admin)", 3),
    bullet("Admin logs in to the Web Portal.", 0),
    bullet("Admin navigates to the Bookings module.", 0),
    bullet("Admin reviews the customer's payment receipt image via the Booking Detail dialog.", 0),
    bullet("Admin clicks Approve (status → \"confirmed\") or Reject (status → \"cancelled\") with an optional note.", 0),
    bullet("System logs the action in audit_logs.", 0),

    heading("Task 7: KYC Verification (Admin)", 3),
    bullet("Admin navigates to User Management → Customers tab.", 0),
    bullet("Admin finds a customer with kycStatus: \"pending\".", 0),
    bullet("Admin opens the KYC dialog, views the uploaded license image, and enters the expiry date.", 0),
    bullet("Admin clicks Verify or Reject.", 0),

    heading("Task 8: Fleet (Inventory) Management (Admin)", 3),
    bullet("Admin navigates to the Inventory module.", 0),
    bullet("Admin clicks Add Vehicle and fills in vehicle details: name, brand, type, transmission, fuel, capacity, price per day, odometer, status, and uploads a photo.", 0),
    bullet("Admin saves; the vehicle is written to the vehicles Firestore collection.", 0),
    bullet("Admin can Edit or mark a vehicle as Unavailable.", 0),

    heading("Task 9: Pickup & Return Inspection (Staff)", 3),
    bullet("When a confirmed booking's pickup date arrives, Staff opens the Booking Detail.", 0),
    bullet("Staff performs Pickup Inspection — records odometer, fuel level, and notes. Status → \"active\".", 0),
    bullet("On the rental end date, Staff performs Return Inspection. Status → \"completed\".", 0),

    heading("1.4 Step-by-Step Workflow: Complete Customer Rental Lifecycle", 2),
    para("The table below maps each customer action to the system response in sequence:"),
    makeTable(
      ["Step", "Actor", "Action", "System Response"],
      [
        ["1", "Customer", "Register with email, name, phone, password", "Firebase Auth creates UID; Firestore writes users/{uid} with kycStatus: unverified"],
        ["2", "Customer", "Submit KYC (license photo + number + expiry)", "Image encoded to Base64; Firestore updates kycStatus: pending"],
        ["3", "Admin", "Review KYC in User Management", "Admin clicks Verify; Firestore sets kycStatus: verified; audit log written"],
        ["4", "Customer", "Browse vehicles on Dashboard tab", "App queries Firestore vehicles collection; renders cards filtered by type and availability"],
        ["5", "Customer", "Select dates and tap Book Now", "App checks kycStatus == verified; Firestore creates booking with status: pending_payment"],
        ["6", "Customer", "Upload GCash receipt within 10 minutes", "Receipt Base64-encoded; Firestore updates booking status: awaiting_approval"],
        ["7", "Admin", "Review payment and click Approve", "Firestore sets booking status: confirmed; audit log written; mobile app receives real-time update"],
        ["8", "Customer", "View Milestone Tracker", "StreamBuilder reflects current booking status live"],
        ["9", "Staff", "Perform Pickup Inspection on pickup date", "Firestore records inspection data; status → active"],
        ["10", "Staff", "Perform Return Inspection on return date", "Firestore records return data; status → completed"],
      ]
    ),
    tableSpacer(),
    pageBreak(),
  ];
}

function section2() {
  return [
    heading("2. Wireframes (UI Design)", 1),
    heading("2.1 Mobile App Screens", 2),
    para("The mobile app uses a bottom navigation bar with four main tabs: Home, Bookings, Payments, and Profile."),
    image("mobile_wireframes.png", 600, 380),

    heading("Screen 1: Login Screen", 3),
    para("Purpose: Authenticate existing customers."),
    makeTable(
      ["Component", "Description"],
      [
        ["Logo / Brand Icon", "Centered at the top of the screen"],
        ["Email Text Field", "User enters their registered email address"],
        ["Password Text Field", "Masked input for password"],
        ["Remember Me Checkbox", "Persists login session via SharedPreferences"],
        ["Login Button", "Triggers Firebase Auth sign-in with email and password"],
        ["Register Link", "Navigates to the registration screen"],
      ]
    ),
    tableSpacer(),
    para("Navigation: On success → Main Navigation Screen (Dashboard Tab)"),

    heading("Screen 2: Register Screen", 3),
    para("Purpose: Create a new customer account."),
    makeTable(
      ["Component", "Description"],
      [
        ["First Name, Last Name Fields", "Required text inputs for the customer's full name"],
        ["Email Field", "Input validated for proper email format"],
        ["Phone Number Field", "Philippine mobile number format"],
        ["Password + Confirm Password", "Minimum 8 characters; both fields must match"],
        ["Register Button", "Creates a Firebase Auth account and writes user document to Firestore"],
      ]
    ),
    tableSpacer(),
    para("Navigation: On success → Login Screen"),

    heading("Screen 3: Dashboard / Home Tab", 3),
    para("Purpose: Browse the vehicle fleet and initiate a booking."),
    makeTable(
      ["Component", "Description"],
      [
        ["Date Picker Row", "Pickup date and return date selectors at the top"],
        ["Filter Pills (horizontal scroll)", "All, Sedan, SUV, Pickup Truck, MPV, Crossover"],
        ["Vehicle Cards (ListView)", "Each card: vehicle image, name, type, capacity, price/day, Book Now button"],
        ["Notifications Icon", "Top right corner; shows unread notification count badge"],
      ]
    ),
    tableSpacer(),
    para("Navigation: Tap Book Now → Booking Confirmation screen (only if KYC is verified)"),

    heading("Screen 4: Booking Milestone Tracker", 3),
    para("Purpose: Show the current status and progress of a booking."),
    makeTable(
      ["Component", "Description"],
      [
        ["Vehicle Image & Name", "Confirmation of which vehicle was booked"],
        ["Pickup / Return Dates", "Date summary row"],
        ["Total Amount & Paid Amount", "Financial summary of the booking"],
        ["Milestone Steps", "Horizontal stepper: Pending Payment → Awaiting Approval → Confirmed → Active → Completed"],
        ["Payment Upload Section", "Visible when status is pending_payment; input fields for GCash reference, account name, and receipt photo"],
        ["Cancellation Reason", "Shown if status is cancelled; includes admin notes"],
      ]
    ),
    tableSpacer(),

    heading("Screen 5: Transactions / Payments Tab", 3),
    para("Purpose: List all payment records submitted by the customer."),
    makeTable(
      ["Component", "Description"],
      [
        ["Payment Cards", "Each card: booking reference, date, amount, GCash ref number, status badge (Pending / Verified)"],
        ["Tap to View", "Opens the detail of the corresponding booking"],
      ]
    ),
    tableSpacer(),

    heading("Screen 6: Profile Tab", 3),
    para("Purpose: Manage personal information and KYC verification."),
    makeTable(
      ["Component", "Description"],
      [
        ["Avatar Placeholder", "Initials circle representing the customer"],
        ["Full Name & Email", "Displayed from the Firestore user document"],
        ["KYC Status Badge", "Shows: Unverified / Pending / Verified / Expired"],
        ["Submit KYC Button", "Visible if kycStatus is unverified or expired"],
        ["KYC Form", "License number input, expiry date picker, image upload button"],
        ["Change Password", "Opens a password change dialog"],
        ["Logout Button", "Signs the user out of Firebase Auth"],
      ]
    ),
    tableSpacer(),

    heading("2.2 Admin Web Portal Screens", 2),
    para("The admin portal uses a persistent left sidebar for navigation across all modules."),
    image("admin_wireframes.png", 600, 380),

    heading("Screen A: Admin Login", 3),
    makeTable(
      ["Component", "Description"],
      [
        ["Centered card layout", "Brand logo displayed at the top of the card"],
        ["Email Field", "Admin's registered email address"],
        ["Password Field", "Masked password input"],
        ["Login Button", "Authenticates via Firebase Auth"],
      ]
    ),
    tableSpacer(),

    heading("Screen B: Admin Dashboard", 3),
    makeTable(
      ["Component", "Description"],
      [
        ["Quick Action Pills", "Awaiting Approval, Verify Payments, Awaiting KYC, Returns Due Today"],
        ["Stat Cards (4 per row)", "Total Revenue, Revenue This Month, Total Vehicles, Available Vehicles, Total Customers, Active Bookings, Pending Verification, Cancelled This Month"],
        ["Revenue Bar Chart", "Last 6 months revenue visualization"],
        ["Booking Status Donut Chart", "Breakdown: Completed, Ongoing, Cancelled"],
        ["Top 5 Vehicles Bar Chart", "Most-booked vehicles ranked by usage"],
        ["Recent Activity Table", "Live stream of audit log actions: Time, Admin ID, Action"],
      ]
    ),
    tableSpacer(),

    heading("Screen C: Booking Management", 3),
    makeTable(
      ["Component", "Description"],
      [
        ["Status Filter Tabs", "All, Pending Payment, Awaiting Approval, Confirmed, Active, Completed, Cancelled"],
        ["Bookings Table", "Columns: Customer, Vehicle, Dates, Amount, Balance, Status, Actions"],
        ["Booking Detail Dialog", "Payment receipt viewer, payment records list, Approve/Reject/Add Payment buttons, Pickup/Return Inspection buttons"],
      ]
    ),
    tableSpacer(),

    heading("Screen D: User Management", 3),
    makeTable(
      ["Component", "Description"],
      [
        ["Tabs", "Customers / Staff"],
        ["Customers Table", "Name, Email, Phone, KYC Status, Actions (View KYC, Suspend)"],
        ["KYC Dialog", "License image preview, license number, expiry date input, Verify / Reject buttons"],
        ["Staff Tab", "Staff accounts table with an Add Staff button"],
        ["Add Staff Dialog", "Email, password, role selector (Admin / Staff)"],
      ]
    ),
    tableSpacer(),

    heading("Screen E: Inventory (Fleet Management)", 3),
    makeTable(
      ["Component", "Description"],
      [
        ["Vehicle Table", "Image thumbnail, Name, Brand, Type, Capacity, Price/Day, Status, Edit/Delete Actions"],
        ["Add/Edit Dialog", "Full vehicle form with all fields and image upload"],
        ["Return Inspection Form", "Odometer, fuel level, and condition notes"],
      ]
    ),
    tableSpacer(),

    heading("Screen F: Audit Logs", 3),
    makeTable(
      ["Component", "Description"],
      [
        ["Filter Controls", "Filter by date range and action type"],
        ["Logs Table", "Timestamp, Admin ID, Action description — read-only, append-only"],
      ]
    ),
    tableSpacer(),

    heading("2.3 Navigation Flow", 2),
    para("Admin Portal Navigation:"),
    ...codeBlock([
      "[ Admin Login ]",
      "       |",
      "       v",
      "[ Admin Dashboard ]",
      "       |",
      "  ______|_________________________________________________",
      "  |          |          |          |          |          |",
      "  v          v          v          v          v          v",
      "[Bookings] [Payments] [Inventory] [Users] [Audit Logs] [Settings]",
      "  |                      |          |",
      "  |                      |          |",
      "[Booking             [Add/Edit   [KYC",
      " Detail              Vehicle]    Dialog]",
      " Dialog]",
      "  |",
      "[Pickup / Return Inspection]",
    ]),
    pageBreak(),
  ];
}

function section3() {
  return [
    heading("3. Firestore Database Design", 1),

    heading("3.1 Overview", 2),
    para("The application uses Cloud Firestore (Firebase's NoSQL document database) as the primary data store. Data is organized into top-level collections with nested arrays for related sub-records such as payments and inspections."),
    image("database_diagram.png", 600, 400),

    heading("3.2 Collection: users", 2),
    para("Purpose: Stores customer profile data, KYC verification status, and authentication metadata."),
    para("Document ID: Firebase Auth UID (uid)"),
    heading("Sample Document", 3),
    ...codeBlock([
      "{",
      '  "uid": "xY93kZpqR...",',
      '  "firstName": "Maria",',
      '  "lastName": "Santos",',
      '  "email": "maria.santos@email.com",',
      '  "phone": "09171234567",',
      '  "kycStatus": "verified",',
      '  "licenseNumber": "N01-23-456789",',
      '  "licenseImageBase64": "data:image/jpeg;base64,...",',
      '  "licenseExpiryDate": "2027-06-15T00:00:00.000",',
      '  "kycSubmittedAt": "2026-04-10T14:23:00.000Z",',
      '  "kycApprovedAt": "2026-04-11T09:00:00.000Z",',
      '  "tenantId": "tenant_abc123",',
      '  "createdAt": "2026-04-01T08:00:00.000Z"',
      "}",
    ]),
    heading("Field Descriptions", 3),
    makeTable(
      ["Field", "Type", "Description"],
      [
        ["uid", "String", "Firebase Auth user ID — used as the document ID"],
        ["firstName / lastName", "String", "Customer's full name"],
        ["email", "String", "Login email address"],
        ["phone", "String", "Contact number"],
        ["kycStatus", "String (enum)", "unverified, pending, verified, or expired"],
        ["licenseNumber", "String", "Official driver's license number"],
        ["licenseImageBase64", "String", "Base64-encoded image of the uploaded license"],
        ["licenseExpiryDate", "String (ISO 8601)", "License expiration date; checked on login"],
        ["tenantId", "String", "Multi-tenant identifier to scope data per rental business"],
        ["createdAt", "Timestamp", "Account creation timestamp"],
      ]
    ),
    tableSpacer(),
    heading("CRUD Operations", 3),
    makeTable(
      ["Operation", "When", "Method"],
      [
        ["Create", "User registers", "_db.collection('users').doc(uid).set({...})"],
        ["Read", "Login / profile load", "_db.collection('users').doc(uid).get()"],
        ["Update", "KYC submission / admin approval", ".update({...}) or .set({...}, SetOptions(merge: true))"],
        ["Delete", "Not implemented", "Accounts are suspended, not deleted"],
      ]
    ),
    tableSpacer(),

    heading("3.3 Collection: vehicles", 2),
    para("Purpose: Master catalog of all vehicles available for rental."),
    para("Document ID: Auto-generated Firestore ID"),
    heading("Sample Document", 3),
    ...codeBlock([
      "{",
      '  "name": "Toyota Vios",',
      '  "brand": "Toyota",',
      '  "type": "Sedan",',
      '  "transmission": "Automatic",',
      '  "fuel": "Gasoline",',
      '  "capacity": 5,',
      '  "pricePerDay": 1500.00,',
      '  "imageUrl": "data:image/jpeg;base64,...",',
      '  "odometer": 12000,',
      '  "status": "available",',
      '  "tenantId": "tenant_abc123"',
      "}",
    ]),
    heading("Field Descriptions", 3),
    makeTable(
      ["Field", "Type", "Description"],
      [
        ["name", "String", "Vehicle display name (e.g., Toyota Vios)"],
        ["brand", "String", "Manufacturer brand"],
        ["type", "String", "Sedan, SUV, Pickup Truck, MPV, or Crossover"],
        ["transmission", "String", "Automatic or Manual"],
        ["fuel", "String", "Gasoline or Diesel"],
        ["capacity", "Integer", "Number of passenger seats"],
        ["pricePerDay", "Double", "Daily rental rate in Philippine Peso (PHP)"],
        ["imageUrl", "String", "Base64-encoded vehicle photo or network URL"],
        ["odometer", "Integer", "Current odometer reading in kilometers"],
        ["status", "String", "available, rented, maintenance, or unavailable"],
        ["tenantId", "String", "Owning tenant (rental business)"],
      ]
    ),
    tableSpacer(),
    heading("CRUD Operations", 3),
    makeTable(
      ["Operation", "When", "Method"],
      [
        ["Create", "Admin adds vehicle", "_db.collection('vehicles').add({...})"],
        ["Read", "Customer browses fleet", ".where('status', isEqualTo: 'available').get()"],
        ["Update", "Admin edits details or changes status", ".doc(id).update({...})"],
        ["Delete", "Admin removes vehicle", ".doc(id).delete()"],
      ]
    ),
    tableSpacer(),

    heading("3.4 Collection: bookings", 2),
    para("Purpose: Tracks all rental booking records, including payment history and vehicle inspection data."),
    para("Document ID: Auto-generated Firestore ID"),
    heading("Sample Document", 3),
    ...codeBlock([
      "{",
      '  "userId": "xY93kZpqR...",',
      '  "customerName": "Maria Santos",',
      '  "vehicleId": "abc123xyz",',
      '  "vehicleName": "Toyota Vios",',
      '  "pickupDate": "2026-05-25",',
      '  "returnDate": "2026-05-28",',
      '  "totalAmount": 4500.00,',
      '  "paidAmount": 4500.00,',
      '  "securityDeposit": 5000.00,',
      '  "securityDepositStatus": "pending",',
      '  "status": "confirmed",',
      '  "payments": [',
      "    {",
      '      "date": "2026-05-24T20:30:00.000Z",',
      '      "method": "GCash",',
      '      "amount": 4500.00,',
      '      "referenceNumber": "GC-20260524-001",',
      '      "accountName": "Maria Santos",',
      '      "receiptUrl": "data:image/jpeg;base64,...",',
      '      "status": "verified"',
      "    }",
      "  ],",
      '  "inspections": [',
      "    {",
      '      "type": "pickup",',
      '      "date": "2026-05-25T08:00:00.000Z",',
      '      "odometer": 12000,',
      '      "fuel": 8,',
      '      "notes": "No visible damage at pickup."',
      "    }",
      "  ],",
      '  "cancellationReason": null,',
      '  "notes": "Payment confirmed via GCash.",',
      '  "createdAt": "2026-05-24T20:10:00.000Z"',
      "}",
    ]),
    heading("Booking Status Lifecycle", 3),
    ...codeBlock([
      "pending_payment  →  awaiting_approval  →  confirmed  →  active  →  completed",
      "                                        ↘  cancelled",
    ]),
    tableSpacer(),
    makeTable(
      ["Status", "Meaning"],
      [
        ["pending_payment", "Booking created; customer must upload payment within 10 minutes"],
        ["awaiting_approval", "Payment receipt submitted; waiting for admin verification"],
        ["confirmed", "Admin approved the payment; rental is scheduled"],
        ["active", "Pickup inspection completed; vehicle is currently on rent"],
        ["completed", "Return inspection done; rental has ended"],
        ["cancelled", "Admin rejected the booking or customer did not pay in time"],
      ]
    ),
    tableSpacer(),
    heading("CRUD Operations", 3),
    makeTable(
      ["Operation", "When", "Method"],
      [
        ["Create", "Customer confirms booking", "_db.collection('bookings').add({...})"],
        ["Read", "Customer views My Bookings", ".where('userId', isEqualTo: uid).orderBy('pickupDate', descending: true).get()"],
        ["Update (customer)", "Customer submits payment", ".update({ status: 'awaiting_approval', payments: FieldValue.arrayUnion([...]) })"],
        ["Update (admin)", "Admin approves / rejects", ".update({ status: 'confirmed' })  or  .update({ status: 'cancelled' })"],
        ["Real-time stream", "Admin dashboard live view", ".snapshots() — StreamBuilder listens for changes"],
      ]
    ),
    tableSpacer(),

    heading("3.5 Collection: audit_logs", 2),
    para("Purpose: Immutable record of all admin and system actions for security and accountability."),
    para("Document ID: Auto-generated Firestore ID"),
    heading("Sample Document", 3),
    ...codeBlock([
      "{",
      '  "adminId": "admin@orangecrush.com",',
      '  "action": "Approved KYC for user: Maria Santos",',
      '  "targetId": "xY93kZpqR...",',
      '  "targetType": "user",',
      '  "timestamp": "2026-05-24T09:00:00.000Z"',
      "}",
    ]),
    heading("Field Descriptions", 3),
    makeTable(
      ["Field", "Type", "Description"],
      [
        ["adminId", "String", "Email or UID of the admin who performed the action"],
        ["action", "String", "Human-readable description of what was done"],
        ["targetId", "String", "ID of the affected document (user, booking, or vehicle)"],
        ["targetType", "String", "Type of document affected: user, booking, or vehicle"],
        ["timestamp", "Timestamp", "Server-side timestamp of when the action occurred"],
      ]
    ),
    tableSpacer(),
    heading("CRUD Operations", 3),
    makeTable(
      ["Operation", "Rule"],
      [
        ["Create", "Automatically written after every admin action (approve, reject, update)"],
        ["Read", "Admin Audit Logs screen — ordered by timestamp descending"],
        ["Update / Delete", "NOT ALLOWED — logs are append-only for data integrity"],
      ]
    ),
    tableSpacer(),

    heading("3.6 Firestore Security Rules (Conceptual)", 2),
    ...codeBlock([
      "rules_version = '2';",
      "service cloud.firestore {",
      "  match /databases/{database}/documents {",
      "",
      "    // Users can read/write only their own profile",
      "    match /users/{userId} {",
      "      allow read, update: if request.auth.uid == userId;",
      "      allow create: if request.auth != null;",
      "    }",
      "",
      "    // Vehicles are readable by all authenticated users",
      "    match /vehicles/{vehicleId} {",
      "      allow read: if request.auth != null;",
      "      allow write: if isAdmin();",
      "    }",
      "",
      "    // Bookings are readable by the owner or admin",
      "    match /bookings/{bookingId} {",
      "      allow read: if request.auth.uid == resource.data.userId || isAdmin();",
      "      allow create: if request.auth != null;",
      "      allow update: if request.auth.uid == resource.data.userId || isAdmin();",
      "    }",
      "",
      "    // Audit logs — admin read and write only",
      "    match /audit_logs/{logId} {",
      "      allow read, write: if isAdmin();",
      "    }",
      "",
      "    function isAdmin() {",
      "      return get(/databases/$(database)/documents/users/$(request.auth.uid))",
      "               .data.role in ['admin', 'staff'];",
      "    }",
      "  }",
      "}",
    ]),
    pageBreak(),
  ];
}

function section4() {
  return [
    heading("4. REST API Integration", 1),

    heading("4.1 Overview", 2),
    para("The OrangeCrush system primarily interacts with Firebase's REST-equivalent SDKs (Firestore, Firebase Auth, Firebase Storage). The Flutter SDK abstracts all HTTP calls into typed Dart methods, but the underlying REST endpoints are documented below for transparency and integration reference."),

    heading("4.2 Firebase Authentication REST API", 2),
    para("The Firebase Auth SDK internally maps to REST endpoints at: https://identitytoolkit.googleapis.com/v1/"),

    heading("Endpoint 1: Sign In with Email and Password", 3),
    makeTable(
      ["Property", "Value"],
      [
        ["Method", "POST"],
        ["Endpoint", "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key={API_KEY}"],
        ["Used In", "AuthRepository.login()"],
      ]
    ),
    tableSpacer(),
    para("Request Body:"),
    ...codeBlock([
      "{",
      '  "email": "customer@email.com",',
      '  "password": "SecurePassword123",',
      '  "returnSecureToken": true',
      "}",
    ]),
    para("Success Response:"),
    ...codeBlock([
      "{",
      '  "idToken": "eyJhbGciOiJSUzI1Ni...",',
      '  "email": "customer@email.com",',
      '  "refreshToken": "AEu4IL1...",',
      '  "expiresIn": "3600",',
      '  "localId": "xY93kZpqR...",',
      '  "registered": true',
      "}",
    ]),
    para("Usage: The idToken is automatically attached by the SDK to all Firestore and Storage requests as a Bearer token."),

    heading("Endpoint 2: Create New User (Register)", 3),
    makeTable(
      ["Property", "Value"],
      [
        ["Method", "POST"],
        ["Endpoint", "https://identitytoolkit.googleapis.com/v1/accounts:signUp?key={API_KEY}"],
        ["Used In", "AuthRepository.register()"],
      ]
    ),
    tableSpacer(),
    para("Request Body:"),
    ...codeBlock([
      "{",
      '  "email": "newcustomer@email.com",',
      '  "password": "SecurePassword123",',
      '  "returnSecureToken": true',
      "}",
    ]),
    para("Success Response:"),
    ...codeBlock([
      "{",
      '  "idToken": "eyJhbGciOiJSUzI1Ni...",',
      '  "email": "newcustomer@email.com",',
      '  "refreshToken": "AEu4IL1...",',
      '  "expiresIn": "3600",',
      '  "localId": "newUserUID"',
      "}",
    ]),

    heading("4.3 Cloud Firestore REST API", 2),
    para("Base URL: https://firestore.googleapis.com/v1/projects/{PROJECT_ID}/databases/(default)/documents/"),

    heading("Endpoint 3: Create a Booking Document", 3),
    makeTable(
      ["Property", "Value"],
      [
        ["Method", "POST"],
        ["Endpoint", ".../documents/bookings"],
        ["Header", "Authorization: Bearer {idToken}"],
        ["Used In", "BookingRepository.createBooking()"],
      ]
    ),
    tableSpacer(),
    para("Flutter SDK Equivalent:"),
    ...codeBlock([
      "_db.collection('bookings').add({",
      "  'userId': 'xY93kZpqR...',",
      "  'vehicleId': 'vehicle001',",
      "  'vehicleName': 'Toyota Vios',",
      "  'pickupDate': '2026-05-25',",
      "  'returnDate': '2026-05-28',",
      "  'totalAmount': 4500.00,",
      "  'status': 'pending_payment',",
      "  'payments': [],",
      "  'inspections': [],",
      "  'createdAt': FieldValue.serverTimestamp(),",
      "});",
    ]),
    para("Success Response: Returns the new document with its generated ID and createTime timestamp."),

    heading("Endpoint 4: Query Bookings for a Specific User", 3),
    makeTable(
      ["Property", "Value"],
      [
        ["Method", "POST"],
        ["Endpoint", ".../documents:runQuery"],
        ["Header", "Authorization: Bearer {idToken}"],
        ["Used In", "BookingRepository.fetchBookings()"],
      ]
    ),
    tableSpacer(),
    para("Request Body:"),
    ...codeBlock([
      "{",
      '  "structuredQuery": {',
      '    "from": [{"collectionId": "bookings"}],',
      '    "where": {',
      '      "fieldFilter": {',
      '        "field": {"fieldPath": "userId"},',
      '        "op": "EQUAL",',
      '        "value": {"stringValue": "xY93kZpqR..."}',
      "      }",
      "    },",
      '    "orderBy": [',
      '      {"field": {"fieldPath": "pickupDate"}, "direction": "DESCENDING"}',
      "    ]",
      "  }",
      "}",
    ]),
    para("Success Response: Returns an array of matching booking documents with all fields."),

    heading("Endpoint 5: Update Booking Status (Submit Payment)", 3),
    makeTable(
      ["Property", "Value"],
      [
        ["Method", "PATCH"],
        ["Endpoint", ".../documents/bookings/{bookingId}?updateMask.fieldPaths=status&updateMask.fieldPaths=payments"],
        ["Header", "Authorization: Bearer {idToken}"],
        ["Used In", "BookingRepository.submitPayment()"],
      ]
    ),
    tableSpacer(),
    para("Flutter SDK Equivalent:"),
    ...codeBlock([
      "_db.collection('bookings').doc(bookingId).update({",
      "  'status': 'awaiting_approval',",
      "  'payments': FieldValue.arrayUnion([",
      "    {",
      "      'date': '2026-05-24T20:30:00.000Z',",
      "      'method': 'GCash',",
      "      'amount': 4500.00,",
      "      'referenceNumber': 'GC-20260524-001',",
      "      'accountName': 'Maria Santos',",
      "      'receiptUrl': 'data:image/jpeg;base64,...',",
      "      'status': 'pending',",
      "    }",
      "  ]),",
      "});",
    ]),
    para("Success Response: 200 OK with the updated document fields."),

    heading("4.4 API-to-App Mapping", 2),
    makeTable(
      ["API Operation", "Flutter Location", "App Effect"],
      [
        ["Auth: signInWithPassword", "AuthRepository.login()", "Authenticates user; grants access to protected screens"],
        ["Auth: signUp", "AuthRepository.register()", "Creates account and writes Firestore user document"],
        ["Firestore get users/{uid}", "AuthRepository.fetchProfile()", "Populates Profile tab with user data and KYC status"],
        ["Firestore get vehicles", "CarRepository.fetchVehicles()", "Populates Dashboard with available vehicles"],
        ["Firestore add bookings", "BookingRepository.createBooking()", "Creates new rental record; triggers 10-minute payment timer"],
        ["Firestore update bookings", "BookingRepository.submitPayment()", "Updates booking with receipt; triggers admin review"],
        ["Firestore snapshots() stream", "Admin DashboardScreen", "Real-time live update of activities and booking stats"],
        ["Firestore set KYC fields", "AuthRepository.submitKyc()", "Updates kycStatus; enforced during booking creation"],
      ]
    ),
    tableSpacer(),
    pageBreak(),
  ];
}

function section5() {
  return [
    heading("5. Data Flow & System Explanation", 1),

    heading("5.1 System Architecture Overview", 2),
    para("The OrangeCrush system follows a three-tier architecture:"),
    bullet("Presentation Layer: Flutter Mobile App (customer) + Flutter Web App (admin)"),
    bullet("Business Logic Layer: Dart/Flutter BLoC state management + Repository pattern"),
    bullet("Data Layer: Firebase Cloud Firestore (database) + Firebase Auth (authentication) + Base64 encoding (file storage)"),
    image("dataflow_diagram.png", 600, 420),

    heading("5.2 Data Flow: User Registration & Login", 2),
    ...codeBlock([
      "[User Input]  →  [AuthRepository.register()]  →  [Firebase Auth SDK]",
      "                                                         |",
      "                                               [Firebase REST API]",
      "                                               POST /accounts:signUp",
      "                                                         |",
      "                                               [Auth: Creates UID]",
      "                                                         |",
      "                                    [Firestore: users.doc(uid).set({...})]",
      "                                                         |",
      "                                               [Profile stored in Firestore]",
      "                                                         |",
      "                              [Mobile UI: Navigates to Dashboard, loads profile]",
    ]),

    heading("5.3 Data Flow: Booking Creation & Payment", 2),
    ...codeBlock([
      "[Customer selects vehicle + dates]",
      "         |",
      "[App checks: users/{uid}.kycStatus == 'verified']",
      "   |                           |",
      "   | Not verified              | Verified",
      "   |                           |",
      "[Show KYC warning]   [BookingRepository.createBooking()]",
      "                               |",
      "               [Firestore: bookings.add({status: 'pending_payment'})]",
      "                               |",
      "               [UI: Shows payment form with 10-minute countdown timer]",
      "                               |",
      "               [Customer uploads GCash receipt image]",
      "                               |",
      "               [Receipt image → Base64 encoding]",
      "                               |",
      "               [BookingRepository.submitPayment()]",
      "                               |",
      "               [Firestore: bookings.update({",
      "                 status: 'awaiting_approval',",
      "                 payments: FieldValue.arrayUnion([paymentRecord])",
      "               })]",
      "                               |",
      "               [Admin Portal: StreamBuilder receives update]",
      "                               |",
      "               [Admin Portal: Booking appears in Awaiting Approval list]",
    ]),

    heading("5.4 Data Flow: Admin Approval", 2),
    ...codeBlock([
      "[Admin clicks 'Approve' in Booking Detail Dialog]",
      "         |",
      "[Admin Portal: Firestore update]",
      "  bookings/{id}: { status: 'confirmed', notes: 'Payment verified' }",
      "         |",
      "[Firestore: audit_logs.add({",
      "  adminId: 'admin@orangecrush.com',",
      "  action: 'Approved booking KJa82mNxP...',",
      "  timestamp: serverTimestamp()",
      "})]",
      "         |",
      "[Mobile App: StreamBuilder listening to bookings/{id}]",
      "         |",
      "[Mobile UI: Status updates to 'Confirmed' in Milestone Tracker]",
      "         |",
      "[App: Renders in-app notification for customer]",
    ]),

    heading("5.5 Data Flow: Real-Time Updates", 2),
    para("Both the Admin Web Portal and the Customer Mobile App use Firestore real-time streams (snapshots()) to receive live data updates without polling:"),
    ...codeBlock([
      "// Admin Dashboard — live activity feed",
      "firestoreService.getActivityStream()",
      "  → .collection('audit_logs').orderBy('timestamp').snapshots()",
      "",
      "// Customer Booking Tracker — live status update",
      "_db.collection('bookings').doc(bookingId).snapshots()",
      "  → Automatically rebuilds the UI on every server-side change",
    ]),

    heading("5.6 Error Handling & Validation", 2),
    heading("Client-Side Validation (Mobile App)", 3),
    makeTable(
      ["Screen", "Validation Rule"],
      [
        ["Register", "Email format check; password minimum 8 characters; password confirmation must match"],
        ["Login", "Empty field check before submission to Firebase"],
        ["Booking", "Pickup date must be before return date; dates cannot be in the past"],
        ["KYC Submission", "License number required; expiry date must be in the future; image file required"],
        ["Payment", "GCash reference number required; amount must be non-zero; receipt image required"],
      ]
    ),
    tableSpacer(),
    heading("Repository-Level Error Handling", 3),
    para("All repository methods are wrapped in try-catch blocks to gracefully handle Firebase exceptions:"),
    ...codeBlock([
      "Future<bool> login(String email, String password) async {",
      "  try {",
      "    await _auth.signInWithEmailAndPassword(email: email, password: password);",
      "    return true;",
      "  } on FirebaseAuthException catch (e) {",
      "    // e.code: 'user-not-found', 'wrong-password', 'network-request-failed'",
      "    print('Login error: ${e.code} - ${e.message}');",
      "    return false;",
      "  } catch (e) {",
      "    print('Unexpected error: $e');",
      "    return false;",
      "  }",
      "}",
    ]),
    heading("Common Error Codes and Handling", 3),
    makeTable(
      ["Error", "Source", "User-Facing Handling"],
      [
        ["user-not-found", "Firebase Auth", "Show: 'Email not registered'"],
        ["wrong-password", "Firebase Auth", "Show: 'Incorrect password'"],
        ["email-already-in-use", "Firebase Auth", "Show: 'Email already registered'"],
        ["network-request-failed", "Firebase Auth/Firestore", "Show: 'No internet connection'"],
        ["permission-denied", "Firestore Security Rules", "Show: 'Access denied'; log out if needed"],
        ["KYC not verified", "App logic check", "Block booking creation; redirect to KYC form"],
        ["KYC expired", "App logic on login", "Set kycStatus: expired; block bookings; prompt re-verification"],
      ]
    ),
    tableSpacer(),

    heading("5.7 KYC Expiration Enforcement Flow", 2),
    para("The system automatically detects expired licenses on every login:"),
    ...codeBlock([
      "[User Login — Firebase Auth succeeds]",
      "         |",
      "[Fetch users/{uid} from Firestore]",
      "         |",
      "[Check: licenseExpiryDate < DateTime.now()]",
      "   |                            |",
      "   | Expired                    | Not Expired",
      "   |                            |",
      "[Update kycStatus: 'expired']  [Proceed normally to Dashboard]",
      "[Write system audit log note]",
      "         |",
      "[Mobile UI: Shows KYC Expired warning banner]",
      "[Booking creation blocked until user re-submits KYC]",
      "[Admin must re-verify before the user can book again]",
    ]),

    heading("5.8 Multi-Tenant Data Isolation", 2),
    para("The system supports multiple rental businesses (tenants) running on a single platform. Data isolation is enforced through a tenantId field on all major Firestore documents:"),
    ...codeBlock([
      "// All queries are automatically scoped to the logged-in admin's tenant",
      "_db.collection('vehicles')",
      "   .where('tenantId', isEqualTo: currentTenantId)",
      "   .get()",
      "",
      "_db.collection('bookings')",
      "   .where('tenantId', isEqualTo: currentTenantId)",
      "   .where('userId', isEqualTo: uid)",
      "   .get()",
    ]),
    para("This ensures that:"),
    bullet("Admins of Tenant A cannot see vehicles, bookings, or customers of Tenant B."),
    bullet("Customer mobile apps dynamically load the branding (logo, colors) of the specific tenant they are registered under."),
    bullet("Revenue reports, audit logs, and KYC queues are fully isolated per business."),
  ];
}

// ─── Build Document ──────────────────────────────────────────────────────────

async function buildDoc() {
  const children = [
    ...coverPage(),
    ...tocSection(),
    ...section1(),
    ...section2(),
    ...section3(),
    ...section4(),
    ...section5(),
  ];

  const doc = new Document({
    styles: {
      default: {
        document: {
          run: { font: "Calibri", size: 22, color: "000000" },
        },
        heading1: {
          run: { font: "Calibri", size: 36, bold: true, color: "000000" },
          paragraph: { spacing: { before: 400, after: 200 } },
        },
        heading2: {
          run: { font: "Calibri", size: 28, bold: true, color: "000000" },
          paragraph: { spacing: { before: 300, after: 120 } },
        },
        heading3: {
          run: { font: "Calibri", size: 24, bold: true, color: "000000" },
          paragraph: { spacing: { before: 200, after: 80 } },
        },
      },
    },
    sections: [
      {
        properties: {
          page: {
            margin: {
              top: convertInchesToTwip(1),
              right: convertInchesToTwip(1),
              bottom: convertInchesToTwip(1),
              left: convertInchesToTwip(1),
            },
          },
        },
        children,
      },
    ],
  });

  const buffer = await Packer.toBuffer(doc);
  const outPath = path.join(__dirname, "OrangeCrush_System_Design_Document.docx");
  fs.writeFileSync(outPath, buffer);
  console.log("✅ Document generated: " + outPath);
}

buildDoc().catch(err => {
  console.error("❌ Error:", err);
  process.exit(1);
});
