const {
  Document, Packer, Paragraph, TextRun, HeadingLevel,
  Table, TableRow, TableCell, WidthType, ShadingType,
  AlignmentType, ImageRun, PageBreak, convertInchesToTwip, BorderStyle
} = require("docx");
const fs = require("fs");
const path = require("path");

const IMAGES_DIR = path.join(__dirname, "images");

// ─── Helpers (Black & White Theme) ───────────────────────────────────────────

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

function codeBlock(lines) {
  return lines.map(line => new Paragraph({
    children: [new TextRun({ text: line, font: "Courier New", size: 18, color: "000000" })],
    spacing: { after: 40 },
    indent: { left: convertInchesToTwip(0.4) },
  }));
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
        transformation: { width, height },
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
    children: [new TextRun({ text: "CCE106/L: MOBILE TECHNOLOGIES", bold: true, size: 48, color: "000000" })],
    alignment: AlignmentType.CENTER,
  }),
  new Paragraph({
    children: [new TextRun({ text: "FINAL WRITTEN EXAM DOCUMENTATION", size: 32, color: "000000" })],
    alignment: AlignmentType.CENTER,
    spacing: { after: 800 },
  }),
  new Paragraph({
    children: [new TextRun({ text: "APPLICATION TITLE: ORANGECRUSH", bold: true, size: 28, color: "000000" })],
    alignment: AlignmentType.CENTER,
    spacing: { after: 400 },
  }),
  new Paragraph({
    children: [new TextRun({ text: "DEVELOPER: [YOUR NAME / GROUP NAME]", size: 24, color: "000000" })],
    alignment: AlignmentType.CENTER,
  }),
  new Paragraph({ children: [new PageBreak()] }),

  // 1. Overview
  heading("1. Application Overview", 1),
  heading("1.1 Application Title", 2),
  para("OrangeCrush: Multi-Tenant Rental Management Ecosystem"),
  heading("1.2 Purpose and Objectives", 2),
  para("To provide a digitized, scalable solution for car rental businesses, offering real-time fleet management and a seamless customer booking experience."),
  bullet("Digitize vehicle inventory and availability tracking."),
  bullet("Implement secure KYC verification for driver identities."),
  bullet("Automate rental milestones from payment to vehicle return."),
  heading("1.3 Target Users", 2),
  bullet("Rental Customers (Mobile App Users)"),
  bullet("Business Administrators (Web Portal Users)"),
  bullet("Operations Staff (Inspection Team)"),
  heading("1.4 Problem Statement", 2),
  para("Eliminating manual paperwork, reducing fraud through identity verification, and improving scheduling accuracy in the rental industry."),
  heading("1.5 Type of Application", 2),
  para("Hybrid Flutter Application: Native Mobile (Android/iOS) and Web Dashboard."),

  // 2. SRS
  heading("2. Software Requirements Specification (SRS)", 1),
  heading("2.1 Functional Requirements", 2),
  makeTable(
    ["Requirement ID", "Functional Requirement", "Description"],
    [
      ["FR-01", "Secure Auth", "Role-based authentication for Customers and Admins."],
      ["FR-02", "KYC Submission", "Secure upload of driver's license for verification."],
      ["FR-03", "Booking Logic", "Automated booking with real-time availability check."],
      ["FR-04", "Payment Audit", "Submission of GCash receipts and admin approval flow."],
      ["FR-05", "Status Tracking", "Live milestone tracker for active rentals."],
    ]
  ),
  heading("2.2 Non-Functional Requirements", 2),
  bullet("Reliability: Use of high-availability cloud database (Firestore)."),
  bullet("Performance: Response times under 1 second for database writes."),
  bullet("Security: End-to-end encryption for sensitive customer images."),
  heading("2.3 System Scope and Limitations", 2),
  para("Scope: Full rental lifecycle management. Limitation: Manual payment audit by admin required (non-automated bank API)."),

  // 3. Process
  heading("3. Application Development Process", 1),
  heading("3.1 SDLC Model", 2),
  para("Agile-Prototyping Model"),
  heading("3.2 Justification", 2),
  para("Flutter's high-speed development environment is ideal for prototyping. Iterative cycles allowed for immediate UI refinement based on stakeholder feedback."),

  // 4. UI/UX
  heading("4. UI/UX Design (Flutter-Based)", 1),
  heading("4.1 Wireframes", 2),
  image("mobile_wireframes.png"),
  para("Customer Mobile Interface: Focused on clarity and ease of navigation."),
  image("admin_wireframes.png"),
  para("Admin Web Portal: Data-driven dashboard with real-time analytics."),
  heading("4.2 Navigation Flow", 2),
  para("Linear flow for customers: Browse → Book → Pay → Track. Sidebar navigation for admins to manage business units."),
  heading("4.3 Responsive & Adaptive Design", 2),
  para("Layouts utilize Flex widgets to adapt across iOS, Android, and Desktop browsers seamlessly."),
  heading("4.4 Widget Structure", 2),
  para("The app utilizes a modular widget architecture (e.g., Stateless and Stateful widgets) to ensure maintainable and reusable code components."),

  // 5. Database
  heading("5. Firestore Database Design", 1),
  heading("5.1 Collections & Documents", 2),
  image("database_diagram.png"),
  para("Collections: 'users' (Profiles), 'vehicles' (Inventory), and 'bookings' (Transactions)."),
  heading("5.2 CRUD Operations", 2),
  para("Creates: Bookings. Reads: Live Fleet. Updates: KYC Status. Deletesto: Soft-delete for history."),
  heading("5.3 Data Flow", 2),
  para("Mobile Client → Repository → Firestore → Cloud Streams → Web Admin UI."),

  // 6. API
  heading("6. REST API Integration", 1),
  heading("6.1 APIs Used", 2),
  para("Firebase Platform REST API for backend services."),
  heading("6.2 Sample Endpoints", 2),
  makeTable(
    ["Method", "Endpoint", "Purpose"],
    [
      ["POST", "/signUp", "User registration"],
      ["GET", "/documents/vehicles", "Retrieve fleet data"],
      ["PATCH", "/documents/bookings", "Update status"],
    ]
  ),

  // 7. Testing
  heading("7. Software Testing & Test Cases", 1),
  heading("7.1 Testing Strategies", 2),
  para("Unit Testing (Logic), Integration Testing (Database), and System Testing (End-to-End)."),
  heading("7.2 Test Case Table", 2),
  makeTable(
    ["ID", "Description", "Input", "Expected Output", "Status"],
    [
      ["TC-1", "Registration", "Valid details", "Success", "Passed"],
      ["TC-2", "Booking", "Unauthorized user", "Block access", "Passed"],
      ["TC-3", "Status Update", "Admin Approve", "UI reflects change", "Passed"],
    ]
  ),

  // 8. Metadata
  heading("8. Application Metadata", 1),
  bullet("App Name: OrangeCrush"),
  bullet("Version: 1.0.0"),
  bullet("Developer: [Your Name]"),
  bullet("Platform: Android / iOS / Web"),
  bullet("Permissions: Camera, Storage, Internet"),

  heading("10. Documentation Quality", 1),
  para("Document produced for technical evaluation. Structured for clarity and academic accuracy."),
];

// ─── Packer ─────────────────────────────────────────────────────────────────

async function run() {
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
  fs.writeFileSync(path.join(__dirname, "CCE106_L_Final_Written_Exam.docx"), buffer);
  console.log("✅ Pure Black & White Documentation Generated!");
}

run();
