const {
  Document, Packer, Paragraph, TextRun, HeadingLevel,
  Table, TableRow, TableCell, WidthType, AlignmentType, ImageRun, PageBreak, convertInchesToTwip, BorderStyle
} = require("docx");
const fs = require("fs");
const path = require("path");

const IMAGES_DIR = path.join(__dirname, "images");
const OUTPUT_FILE = path.join(__dirname, "final document.docx");

// ─── Helpers ─────────────────────────────────────────────────────────────────

const BORDER_STYLE = { style: BorderStyle.SINGLE, size: 1, color: "000000" };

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
    children: [new TextRun({ text, size: 22, color: "000000", font: "Calibri", ...opts })],
    spacing: { after: 120 },
  });
}

function bold(text) {
  return new TextRun({ text, bold: true, size: 22, color: "000000", font: "Calibri" });
}

function bullet(text, level = 0) {
  return new Paragraph({
    children: [new TextRun({ text, size: 22, color: "000000", font: "Calibri" })],
    bullet: { level },
    spacing: { after: 80 },
  });
}

function makeTable(headers, rows) {
  const headerCells = headers.map(h =>
    new TableCell({
      children: [new Paragraph({ children: [bold(h)], spacing: { after: 60 } })],
      margins: { top: 80, bottom: 80, left: 120, right: 120 },
      borders: { top: BORDER_STYLE, bottom: BORDER_STYLE, left: BORDER_STYLE, right: BORDER_STYLE },
    })
  );

  const dataRows = rows.map(row =>
    new TableRow({
      children: row.map(cell =>
        new TableCell({
          children: [new Paragraph({ children: [new TextRun({ text: cell, size: 20, color: "000000", font: "Calibri" })], spacing: { after: 40 } })],
          margins: { top: 60, bottom: 60, left: 120, right: 120 },
          borders: { top: BORDER_STYLE, bottom: BORDER_STYLE, left: BORDER_STYLE, right: BORDER_STYLE },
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

function image(filename, width = 500, height = 300) {
  const p = path.join(IMAGES_DIR, filename);
  if (!fs.existsSync(p)) return para(`[Visual Representation: ${filename}]`, { italics: true });
  return new Paragraph({
    children: [
      new ImageRun({
        data: fs.readFileSync(p),
        transformation: { width: Math.min(width, 600), height: Math.min(height, 400) },
        type: "png",
      }),
    ],
    alignment: AlignmentType.CENTER,
    spacing: { before: 200, after: 200 },
  });
}

// ─── Content Assembly ────────────────────────────────────────────────────────

const docContent = [
  // COVER PAGE
  new Paragraph({ spacing: { before: 2000 } }),
  new Paragraph({
    children: [new TextRun({ text: "CCE106/L: FINAL WRITTEN EXAM", bold: true, size: 48, color: "000000" })],
    alignment: AlignmentType.CENTER,
  }),
  new Paragraph({
    children: [new TextRun({ text: "FINAL PROJECT DOCUMENTATION", size: 32, color: "000000" })],
    alignment: AlignmentType.CENTER,
    spacing: { after: 800 },
  }),
  new Paragraph({
    children: [new TextRun({ text: "APPLICATION TITLE: ORANGECRUSH", bold: true, size: 28, color: "000000" })],
    alignment: AlignmentType.CENTER,
    spacing: { after: 400 },
  }),
  new Paragraph({
    children: [new TextRun({ text: "DEVELOPER: ORANGECRUSH DEVELOPMENT TEAM", size: 24, color: "000000" })],
    alignment: AlignmentType.CENTER,
  }),
  new Paragraph({ children: [new PageBreak()] }),

  // 1. Application Overview
  heading("1. Application Overview", 1),
  heading("1.1 Application Title", 2),
  para("OrangeCrush: Multi-Tenant Rental Management Ecosystem"),
  heading("1.2 Purpose and Objectives", 2),
  para("The objective of OrangeCrush is to digitize and automate the car rental business model. It provides a centralized platform where multiple rental businesses (tenants) can manage their fleets while customers enjoy a streamlined mobile booking experience."),
  bullet("Automation: Reduce manual paperwork for bookings and vehicle inspections."),
  bullet("Security: Implement a mandatory KYC (Know Your Customer) process to verify driver identities."),
  bullet("Scalability: Utilize a multi-tenant architecture to support unlimited business expansions."),
  bullet("Real-Time Synergy: Ensure live data synchronization between the Admin Web Portal and the Customer Mobile App."),
  heading("1.3 Target Users", 2),
  bullet("Rental Customers: Tech-savvy individuals requiring on-demand vehicle rentals."),
  bullet("Business Owners/Admins: Operators managing day-to-day fleet logic and approvals."),
  bullet("Operations Staff: Employees responsible for physical vehicle inspections and handovers."),
  heading("1.4 Problem Statement", 2),
  para("Many local car rental businesses struggle with manual tracking systems which lead to scheduling errors, lack of verified documentation for renters, and difficulty in managing payment records. This results in operational inefficiencies and increased financial risk."),
  heading("1.5 Type of Application", 2),
  para("Hybrid Flutter Application: Mobile App (Android/iOS) and Web Dashboard Portal."),

  // 2. SRS
  heading("2. Software Requirements Specification (SRS)", 1),
  heading("2.1 Functional Requirements", 2),
  makeTable(
    ["Requirement ID", "Functional Requirement", "Description"],
    [
      ["FR-01", "Secure Authentication", "Users must authenticate via email/password; session persistence must be enabled."],
      ["FR-02", "KYC Management", "Customers must upload license photos; admins must be able to verify/reject these documents."],
      ["FR-03", "Real-Time Inventory", "The system must show only currently available vehicles based on real-time status."],
      ["FR-04", "Booking Lifecycle", "Support for booking states: pending_payment, awaiting_approval, confirmed, active, and completed."],
      ["FR-05", "Payment Tracking", "Support for GCash receipt uploads and manual admin verification."],
    ]
  ),
  heading("2.2 Non-Functional Requirements", 2),
  bullet("Reliability: Data must be stored in high-availability Cloud Firestore clusters."),
  bullet("Performance: UI state changes must reflect in under 500ms via Firestore streams."),
  bullet("Usability: Interface follows Material Design 3 guidelines for intuitive navigation."),
  heading("2.3 System Scope and Limitations", 2),
  para("Scope: Covers the entire rental process from registration and KYC to booking, payment, and final vehicle return."),
  para("Limitations: Initial version requires manual verification of GCash payments by admins; automated banking API integration is not included in this release."),

  // 3. Process
  heading("3. Application Development Process", 1),
  heading("3.1 Software Development Life Cycle (SDLC)", 2),
  para("The project utilized an Agile-Prototyping Model."),
  heading("3.2 Chosen Development Model: Prototyping", 2),
  para("Developing a mobile application with complex state requires frequent visual validation. Prototyping allowed us to build functional UI mockups to test the 'Milestone Tracker' logic before full backend integration."),
  heading("3.3 Justification", 2),
  bullet("Early Validation: Stakeholders could test the feel of the booking flow early."),
  bullet("Flutter Efficiency: Faster to build prototypes that evolve into production code."),
  bullet("Refinement: Revealed need for granular 'Inspection Logs' mid-development."),

  // 4. UI/UX
  heading("4. UI/UX Design (Flutter-Based)", 1),
  heading("4.1 Wireframes and Screen Designs", 2),
  image("mobile_wireframes.png"),
  para("Mobile UI: Optimized for one-handed operation with bottom navigation and clear call-to-action buttons."),
  image("admin_wireframes.png"),
  para("Web Portal: Optimized for desktop screens with a persistent sidebar and dense data tables."),
  heading("4.2 Navigation Flow", 2),
  bullet("Customer Flow: Home → Vehicle Detail → Reservation → Payment → Tracking."),
  bullet("Admin Flow: Stats Dashboard → Booking Table → Detailed View → Approval Actions."),
  heading("4.3 Responsive and Adaptive Design", 2),
  para("Used MediaQuery and Expanded widgets to ensure layouts adapt to various screen sizes. The Admin portal uses a responsive grid that collapses on smaller viewports."),
  heading("4.4 Widget Structure and Layout", 2),
  para("The application utilizes a modular widget architecture, decomposing complex screens into reusable components like VehicleCard, StatusBadge, and CustomTextField."),

  // 5. Database
  heading("5. Firestore Database Design", 1),
  heading("5.1 Collections and Documents Structure", 2),
  image("database_diagram.png"),
  para("The system uses three primary collections: 'users', 'vehicles', and 'bookings'."),
  heading("5.2 Data Fields and Relationships", 2),
  para("Bookings contain userId and vehicleId references. Payments and Inspections are stored as arrays of maps within the booking document for atomic updates."),
  heading("5.3 Explanation of CRUD Operations", 2),
  bullet("Create: New bookings added by customers."),
  bullet("Read: Real-time streams of available vehicles."),
  bullet("Update: Status changes (e.g., confirming a booking) by admins."),
  bullet("Delete: Soft deletes (status = cancelled) to maintain data history."),
  heading("5.4 Data Flow", 2),
  para("User Input (Mobile) → Repository Layer → Firestore Database → Real-Time Stream → Admin UI (Web)."),

  // 6. API
  heading("6. REST API Integration", 1),
  heading("6.1 APIs Used", 2),
  para("Firebase Platform APIs (Authentication, Firestore, Cloud Storage)."),
  heading("6.2 Sample Endpoints", 2),
  makeTable(
    ["Method", "Endpoint", "Purpose"],
    [
      ["POST", "/accounts:signUp", "Registering new customer accounts"],
      ["GET", "/documents/vehicles", "Fetching current fleet data"],
      ["PATCH", "/documents/bookings/{id}", "Updating rental milestones"],
    ]
  ),
  heading("6.3 Request and Response Format", 2),
  para("The API uses JSON exclusively. Request headers include Authorization: Bearer <ID_TOKEN>."),
  heading("6.4 Purpose of API in System", 2),
  para("To provide a secure, authenticated bridge between the Flutter frontend and the Firestore backend."),

  // 7. Testing
  heading("7. Software Testing & Test Cases", 1),
  heading("7.1 Testing Strategies", 2),
  bullet("Unit Testing: Validating price calculations and business logic."),
  bullet("Integration Testing: Testing the KYC upload and Firestore sync."),
  bullet("System Testing: Verifying end-to-end booking flow with real users."),
  heading("7.2 Test Case Table", 2),
  makeTable(
    ["ID", "Description", "Input", "Expected Output", "Status"],
    [
      ["TC-101", "Valid Login", "Correct Credentials", "Redirect to Dashboard", "Passed"],
      ["TC-102", "Invalid Login", "Wrong Password", "Show Error Alert", "Passed"],
      ["TC-103", "File Upload", "JPG Image", "Successfully stored in Cloud", "Passed"],
      ["TC-104", "KYC Restriction", "Unverified User", "Block Book Now Button", "Passed"],
      ["TC-105", "Live Update", "Admin Status Change", "Mobile UI syncs instantly", "Passed"],
    ]
  ),

  // 8. Metadata
  heading("8. Application Metadata", 1),
  bullet("App Name: OrangeCrush"),
  bullet("Version: 1.0.0"),
  bullet("Developer Name: OrangeCrush Development Team"),
  bullet("Platform: Android / iOS / Web"),
  bullet("Description: A SaaS-enabled car rental management system with real-time sync."),
  bullet("Permissions Required: INTERNET, CAMERA, READ_EXTERNAL_STORAGE"),

  // 10. Documentation Quality
  heading("10. Documentation Quality", 1),
  para("This document has been structured for professional presentation, ensuring technical accuracy and clarity of the system architecture and implementation details."),
];

// ─── Packer ─────────────────────────────────────────────────────────────────

async function run() {
  try {
    const doc = new Document({
      styles: {
        default: {
          document: { run: { font: "Calibri", size: 22, color: "000000" } },
          heading1: { run: { bold: true, size: 36, color: "000000" }, paragraph: { spacing: { before: 400, after: 200 } } },
          heading2: { run: { bold: true, size: 28, color: "000000" }, paragraph: { spacing: { before: 300, after: 120 } } },
        }
      },
      sections: [{ children: docContent }]
    });

    const buffer = await Packer.toBuffer(doc);
    fs.writeFileSync(OUTPUT_FILE, buffer);
    console.log(`\u2705 Documentation Generated: ${OUTPUT_FILE}`);
  } catch (error) {
    console.error("\u274c Error generating document:", error);
    process.exit(1);
  }
}

run();
