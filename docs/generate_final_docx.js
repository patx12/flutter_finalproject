const {
  Document, Packer, Paragraph, TextRun, HeadingLevel,
  Table, TableRow, TableCell, WidthType, ShadingType,
  AlignmentType, ImageRun, PageBreak, convertInchesToTwip
} = require("docx");
const fs = require("fs");
const path = require("path");

const IMAGES_DIR = path.join(__dirname, "images");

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
    children: [new TextRun({ text, size: 22, ...opts })],
    spacing: { after: 120 },
  });
}

function bold(text) {
  return new TextRun({ text, bold: true, size: 22 });
}

function bullet(text, level = 0) {
  return new Paragraph({
    children: [new TextRun({ text, size: 22 })],
    bullet: { level },
    spacing: { after: 80 },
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
          children: [new Paragraph({ children: [new TextRun({ text: cell, size: 20 })], spacing: { after: 40 } })],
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

function image(filename, width = 500, height = 300) {
  const p = path.join(IMAGES_DIR, filename);
  if (!fs.existsSync(p)) return para(`[Image: ${filename} missing]`, { italics: true });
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

// ─── Document Sections ──────────────────────────────────────────────────────

const content = [
  // 1. Cover
  new Paragraph({ spacing: { before: 2000 } }),
  new Paragraph({
    children: [new TextRun({ text: "CCE106/L - FINAL WRITTEN EXAM", bold: true, size: 48 })],
    alignment: AlignmentType.CENTER,
  }),
  new Paragraph({
    children: [new TextRun({ text: "Final Project Documentation: OrangeCrush", size: 32 })],
    alignment: AlignmentType.CENTER,
    spacing: { after: 1000 },
  }),
  new Paragraph({
    children: [new TextRun({ text: "Developer: [Your Name / Research Group Name]", size: 24 })],
    alignment: AlignmentType.CENTER,
  }),
  new Paragraph({ children: [new PageBreak()] }),

  // 1. Application Overview
  heading("1. Application Overview", 1),
  heading("1.1 Application Title", 2),
  para("OrangeCrush"),
  heading("1.2 Purpose and Objectives", 2),
  para("To modernize the car rental industry with an automated multi-tenant platform."),
  bullet("Streamline customer booking experience."),
  bullet("Automate KYC and payment verification."),
  bullet("Centralize fleet management for business owners."),
  heading("1.3 Target Users", 2),
  bullet("Customers (Travelers and Locals)"),
  bullet("Rental Business Admins (Shop Owners)"),
  bullet("Super Admins (Platform Owners)"),
  heading("1.4 Problem Statement", 2),
  para("Manual rental processes lead to overbooking, identity fraud, and operational delays."),
  heading("1.5 Type of Application", 2),
  para("Mobile App (Customer) and Web App (Admin/SaaS)."),

  // 2. SRS
  heading("2. Software Requirements Specification (SRS)", 1),
  heading("2.1 Functional Requirements", 2),
  makeTable(
    ["ID", "Name", "Description"],
    [
      ["FR1", "Auth", "Secure login/register via Firebase"],
      ["FR2", "KYC", "Driver's license upload and verify"],
      ["FR3", "Fleet", "Browse and filter vehicle inventory"],
      ["FR4", "Booking", "Real-time date reservation"],
      ["FR5", "Payment", "GCash receipt and ref # tracking"],
    ]
  ),
  new Paragraph({ spacing: { after: 200 } }),
  heading("2.2 Non-Functional Requirements", 2),
  bullet("Performance: Under 3s load time"),
  bullet("Security: PII and KYC encryption"),
  bullet("Availability: 99.9% uptime"),
  heading("2.3 Scope and Limitations", 2),
  para("Scope includes lifecycle from KYC to vehicle return. Limitations include lack of built-in GPS and instant bank API integration."),

  // 3. Development Process
  heading("3. Application Development Process", 1),
  heading("3.1 SDLC Model", 2),
  para("Prototyping Model"),
  heading("3.2 Justification", 2),
  para("Fits the iterative nature of Flutter development and allows for fast UI feedback during the prototyping phase."),

  // 4. UI/UX
  heading("4. UI/UX Design (Flutter-Based)", 1),
  image("mobile_wireframes.png"),
  para("Uses a clean bottom navigation layout with real-time status tracking and high-contrast visuals."),
  image("admin_wireframes.png"),
  para("Admin portal features a sidebar-driven dashboard with live analytical widgets."),

  // 5. Database
  heading("5. Firestore Database Design", 1),
  image("database_diagram.png", 500, 350),
  heading("5.1 Collections", 2),
  bullet("users: Customer profiles"),
  bullet("vehicles: Fleet catalog"),
  bullet("bookings: Transaction logs"),
  heading("5.2 CRUD Operations", 2),
  para("Leverages Firestore streams for real-time reactivity in the Dashboard and Milestone Tracker."),

  // 6. REST API
  heading("6. REST API Integration", 1),
  makeTable(
    ["Method", "Endpoint", "Purpose"],
    [
      ["POST", "/signInWithPassword", "Identity verification"],
      ["POST", "/documents/bookings", "Creating records"],
      ["PATCH", "/documents/bookings/{id}", "Status updates"],
    ]
  ),
  new Paragraph({ spacing: { after: 200 } }),

  // 7. Testing
  heading("7. Software Testing & Test Cases", 1),
  heading("7.1 Testing Strategies", 2),
  para("Unit, Integration, and End-to-End System Testing."),
  heading("7.2 Test Cases", 2),
  makeTable(
    ["ID", "Description", "Input", "Expected", "Status"],
    [
      ["TC-01", "Registration", "Valid details", "Success", "Passed"],
      ["TC-02", "KYC Check", "Unverified", "Block Booking", "Passed"],
      ["TC-03", "Status Sync", "Admin Approve", "UI Update", "Passed"],
    ]
  ),
  new Paragraph({ spacing: { after: 200 } }),

  // 8. Metadata
  heading("8. Application Metadata", 1),
  bullet("App Name: OrangeCrush"),
  bullet("Version: 1.0.0"),
  bullet("Developer: [Your Name]"),
  bullet("Platform: Android/iOS/Web"),
  bullet("Permissions: Internet, Camera, Notifications"),

  heading("10. Documentation Quality", 1),
  para("This document follows the technical specifications for CCE106/L Final Project requirements."),
];

// ─── Build ──────────────────────────────────────────────────────────

async function run() {
  const doc = new Document({
    styles: {
      default: {
        document: { run: { font: "Calibri", size: 22 } },
        heading1: { run: { bold: true, size: 36, color: "000000" }, paragraph: { spacing: { before: 400, after: 200 } } },
        heading2: { run: { bold: true, size: 28, color: "000000" }, paragraph: { spacing: { before: 300, after: 120 } } },
      }
    },
    sections: [{ children: content }]
  });

  const buffer = await Packer.toBuffer(doc);
  fs.writeFileSync(path.join(__dirname, "CCE106_Final_Documentation.docx"), buffer);
  console.log("✅ Final Documentation Generated!");
}

run();
