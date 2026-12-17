const { Document, Packer, Paragraph, TextRun, HeadingLevel, Table, TableRow, TableCell,
  WidthType, BorderStyle, ShadingType, AlignmentType, LevelFormat } = require('docx');
const fs = require('fs');
const path = require('path');

const navy = '0F2C59';
const teal = '0F766E';
const light = 'F0FDFA';
const soft = 'E2E8F0';

const thin = { style: BorderStyle.SINGLE, size: 4, color: soft };
const borders = { top: thin, bottom: thin, left: thin, right: thin };
const noBorder = {
  top: { style: BorderStyle.NONE, size: 0, color: 'FFFFFF' },
  bottom: { style: BorderStyle.NONE, size: 0, color: 'FFFFFF' },
  left: { style: BorderStyle.NONE, size: 0, color: 'FFFFFF' },
  right: { style: BorderStyle.NONE, size: 0, color: 'FFFFFF' },
};

function p(text, opts = {}) {
  return new Paragraph({
    spacing: { after: opts.after ?? 160, before: opts.before ?? 0, line: 276 },
    alignment: opts.align,
    children: [
      new TextRun({
        text,
        bold: opts.bold,
        italics: opts.italics,
        size: opts.size ?? 22,
        color: opts.color ?? '1E293B',
        font: 'Calibri',
      }),
    ],
  });
}

function h1(text) {
  return new Paragraph({
    heading: HeadingLevel.HEADING_1,
    spacing: { before: 360, after: 180 },
    children: [new TextRun({ text, bold: true, size: 32, color: navy, font: 'Calibri' })],
  });
}

function h2(text) {
  return new Paragraph({
    heading: HeadingLevel.HEADING_2,
    spacing: { before: 280, after: 140 },
    children: [new TextRun({ text, bold: true, size: 26, color: teal, font: 'Calibri' })],
  });
}

function h3(text) {
  return new Paragraph({
    heading: HeadingLevel.HEADING_3,
    spacing: { before: 200, after: 100 },
    children: [new TextRun({ text, bold: true, size: 24, color: navy, font: 'Calibri' })],
  });
}

function bullet(text, numbering) {
  return new Paragraph({
    numbering: { reference: numbering, level: 0 },
    spacing: { after: 80 },
    children: [new TextRun({ text, size: 22, font: 'Calibri', color: '1E293B' })],
  });
}

function step(n, text) {
  return new Paragraph({
    spacing: { after: 100 },
    children: [
      new TextRun({ text: `Step ${n}. `, bold: true, size: 22, color: teal, font: 'Calibri' }),
      new TextRun({ text, size: 22, font: 'Calibri', color: '1E293B' }),
    ],
  });
}

function callout(title, body) {
  return new Table({
    width: { size: 9360, type: WidthType.DXA },
    columnWidths: [9360],
    rows: [
      new TableRow({
        children: [
          new TableCell({
            borders,
            width: { size: 9360, type: WidthType.DXA },
            shading: { type: ShadingType.CLEAR, fill: light },
            children: [
              new Paragraph({
                spacing: { before: 120, after: 60 },
                children: [new TextRun({ text: title, bold: true, size: 22, color: navy, font: 'Calibri' })],
              }),
              new Paragraph({
                spacing: { after: 120 },
                children: [new TextRun({ text: body, size: 21, color: '334155', font: 'Calibri' })],
              }),
            ],
          }),
        ],
      }),
    ],
  });
}

function credTable() {
  const header = (t) =>
    new TableCell({
      borders,
      width: { size: 3120, type: WidthType.DXA },
      shading: { type: ShadingType.CLEAR, fill: navy },
      children: [
        new Paragraph({
          children: [new TextRun({ text: t, bold: true, color: 'FFFFFF', size: 20, font: 'Calibri' })],
        }),
      ],
    });
  const cell = (t, bold = false) =>
    new TableCell({
      borders,
      width: { size: 3120, type: WidthType.DXA },
      children: [
        new Paragraph({
          children: [new TextRun({ text: t, bold, size: 20, font: 'Calibri', color: '1E293B' })],
        }),
      ],
    });
  return new Table({
    width: { size: 9360, type: WidthType.DXA },
    columnWidths: [3120, 3120, 3120],
    rows: [
      new TableRow({ children: [header('Field'), header('What to type'), header('Where')] }),
      new TableRow({
        children: [
          cell('Username', true),
          cell('admin'),
          cell('Sign-in screen — Username box'),
        ],
      }),
      new TableRow({
        children: [
          cell('Password', true),
          cell('admin123'),
          cell('Sign-in screen — Password box'),
        ],
      }),
      new TableRow({
        children: [
          cell('PIN', true),
          cell('Not used in this software'),
          cell('There is no PIN screen'),
        ],
      }),
      new TableRow({
        children: [
          cell('Remember me', true),
          cell('Optional checkbox'),
          cell('Under the Password box'),
        ],
      }),
    ],
  });
}

function menuTable() {
  const rows = [
    ['Dashboard', 'Today’s summary — patients, samples, revenue'],
    ['Patients', 'Search and view registered patients'],
    ['New Order', 'Register visit, select tests, save order'],
    ['Pending Samples', 'Samples waiting to be received / processed'],
    ['Results Entry', 'Enter lab results and print report'],
    ['Verification', 'Optional pathologist approval before print'],
    ['Reports', 'Find, preview, print, or save PDF reports'],
    ['Billing', 'Payments, receipts, outstanding balance'],
    ['Analytics', 'Volume and revenue overview / export'],
    ['Test Catalog', 'View / add / edit tests and prices'],
    ['Settings', 'Letterhead, password change, backup'],
  ];
  const header = (t, w) =>
    new TableCell({
      borders,
      width: { size: w, type: WidthType.DXA },
      shading: { type: ShadingType.CLEAR, fill: teal },
      children: [
        new Paragraph({
          children: [new TextRun({ text: t, bold: true, color: 'FFFFFF', size: 20, font: 'Calibri' })],
        }),
      ],
    });
  const cell = (t, w) =>
    new TableCell({
      borders,
      width: { size: w, type: WidthType.DXA },
      children: [
        new Paragraph({
          children: [new TextRun({ text: t, size: 20, font: 'Calibri', color: '1E293B' })],
        }),
      ],
    });
  return new Table({
    width: { size: 9360, type: WidthType.DXA },
    columnWidths: [2400, 6960],
    rows: [
      new TableRow({ children: [header('Menu (left side)', 2400), header('Purpose', 6960)] }),
      ...rows.map(
        ([a, b]) => new TableRow({ children: [cell(a, 2400), cell(b, 6960)] }),
      ),
    ],
  });
}

const doc = new Document({
  numbering: {
    config: [
      {
        reference: 'bullets',
        levels: [
          {
            level: 0,
            format: LevelFormat.BULLET,
            text: '•',
            alignment: AlignmentType.LEFT,
            style: { paragraph: { indent: { left: 720, hanging: 360 } } },
          },
        ],
      },
      {
        reference: 'tips',
        levels: [
          {
            level: 0,
            format: LevelFormat.BULLET,
            text: '•',
            alignment: AlignmentType.LEFT,
            style: { paragraph: { indent: { left: 720, hanging: 360 } } },
          },
        ],
      },
    ],
  },
  styles: {
    default: {
      document: {
        styles: [
          {
            id: 'Normal',
            run: { font: 'Calibri', size: 22 },
          },
        ],
      },
    },
  },
  sections: [
    {
      properties: {
        page: {
          margin: { top: 720, right: 720, bottom: 720, left: 720 },
        },
      },
      children: [
        new Paragraph({
          alignment: AlignmentType.CENTER,
          spacing: { after: 80 },
          children: [
            new TextRun({
              text: 'FAHAD MEDICAL LABORATORY',
              bold: true,
              size: 36,
              color: navy,
              font: 'Calibri',
            }),
          ],
        }),
        new Paragraph({
          alignment: AlignmentType.CENTER,
          spacing: { after: 80 },
          children: [
            new TextRun({
              text: 'Software User Guide',
              bold: true,
              size: 28,
              color: teal,
              font: 'Calibri',
            }),
          ],
        }),
        new Paragraph({
          alignment: AlignmentType.CENTER,
          spacing: { after: 60 },
          children: [
            new TextRun({
              text: 'Prepared for: Muhammad Adnan (Lab Incharge)',
              size: 22,
              color: '334155',
              font: 'Calibri',
            }),
          ],
        }),
        new Paragraph({
          alignment: AlignmentType.CENTER,
          spacing: { after: 280 },
          children: [
            new TextRun({
              text: 'Offline Windows workstation  |  Version 0.2.0',
              size: 20,
              color: '64748B',
              font: 'Calibri',
            }),
          ],
        }),

        callout(
          'Important — Password vs PIN',
          'This software uses Username + Password only. There is no PIN code anywhere in the app. On the Sign-in screen you only fill Username and Password. To change the password later, go to Settings (left menu) → Password section.',
        ),

        h1('1. Sign-in credentials'),
        p('Use these details the first time you open the software:'),
        new Paragraph({ spacing: { after: 120 }, children: [] }),
        credTable(),
        new Paragraph({ spacing: { before: 160, after: 80 }, children: [] }),
        p('Default login (change after first sign-in):', { bold: true }),
        bullet('Username: admin', 'bullets'),
        bullet('Password: admin123', 'bullets'),
        bullet('PIN: not required / not available', 'bullets'),

        h2('Where to enter the password'),
        step(1, 'Open Fahad Medical Laboratory on the computer.'),
        step(2, 'You will see the Sign-in screen with the lab logo.'),
        step(3, 'In the Username box, type: admin'),
        step(4, 'In the Password box, type: admin123'),
        step(5, '(Optional) Keep “Remember me on this computer” ticked so you stay signed in on this PC.'),
        step(6, 'Click Sign in.'),

        h2('Where to change the password (recommended)'),
        step(1, 'After login, open Settings from the left sidebar (bottom section: System).'),
        step(2, 'Scroll to the Password section.'),
        step(3, 'Type your Current password (admin123 on first use).'),
        step(4, 'Type a New password (minimum 6 characters).'),
        step(5, 'Click Change password.'),
        p('Keep the new password safe. There is still no PIN — only this password.', { italics: true }),

        h1('2. What this software does'),
        p(
          'Fahad Medical Laboratory is an offline desktop app for your lab. Patient data, orders, results, bills, and reports stay on this computer. A starter test catalog (CBC, LFT, RFT, sugar, lipid, TSH, urine, blood group, HBsAg, HCV, Widal, and more) is already loaded with prices and reference limits.',
        ),

        h1('3. Left menu — where everything is'),
        new Paragraph({ spacing: { after: 120 }, children: [] }),
        menuTable(),

        h1('4. Daily workflow (reception → report)'),
        h3('A. Create a new order'),
        step(1, 'Click New Order.'),
        step(2, 'Type the patient name (and phone if available). If the name already exists, pick the match; a new name is registered when you save.'),
        step(3, 'Type the referring doctor name the same way.'),
        step(4, 'Search and add tests (or use quick-code chips).'),
        step(5, 'Check price / discount if needed, then save the order.'),
        step(6, 'You can print specimen labels from the order flow when available.'),

        h3('B. Pending samples'),
        step(1, 'Open Pending Samples.'),
        step(2, 'Mark samples as collected / received when they reach the bench.'),

        h3('C. Enter results'),
        step(1, 'Open Results Entry.'),
        step(2, 'Select the visit / order.'),
        step(3, 'Enter each result. High / low / critical flags appear automatically from reference ranges.'),
        step(4, 'If a test cannot be done, mark it Unable to perform with a reason.'),
        step(5, 'When all results are complete, use Preview or Print for the PDF report.'),

        h3('D. Verification (optional)'),
        p(
          'By default, printing does not require pathologist verification. If the owner turns on “Require verification before a report can be printed” in Settings, then:',
        ),
        step(1, 'Open Verification.'),
        step(2, 'Review and approve the visit.'),
        step(3, 'Then print from Results Entry or Reports.'),

        h3('E. Reports'),
        step(1, 'Open Reports.'),
        step(2, 'Find the patient / order.'),
        step(3, 'Preview, print, or save the PDF.'),
        p(
          'The printed report matches the Fahad Medical Laboratory letterhead style (patient block, navy section headers, results table, remarks, signatures, address footer).',
          { italics: true },
        ),

        h3('F. Billing'),
        step(1, 'Open Billing.'),
        step(2, 'Find the visit and record payment.'),
        step(3, 'Print or save the receipt if needed.'),

        h1('5. Test Catalog — already included tests'),
        p('These tests are ready on first launch (with units, prices in Rs, and reference limits where applicable):'),
        bullet('Hematology: Complete Blood Count (CBC), ESR', 'tips'),
        bullet('Biochemistry: LFT, RFT, Lipid Profile, Fasting Blood Sugar, HbA1c, Calcium, TSH', 'tips'),
        bullet('Microbiology: Urine R/E', 'tips'),
        bullet('Serology: Blood Group, HBsAg, Anti-HCV, Widal', 'tips'),

        h2('How the owner adds a new test'),
        step(1, 'Open Test Catalog.'),
        step(2, 'Click Add test.'),
        step(3, 'Fill Code, Name, Department, Specimen, Price, Unit.'),
        step(4, 'Tick “Text result” for Positive/Negative style tests.'),
        step(5, 'Click Save.'),
        callout(
          'Note for the lab incharge',
          'Starter tests already have reference limits. The Add test screen creates a simple test (name, price, unit). Multi-parameter panels with custom ranges (like a full CBC) are seeded in the starter catalog; ask your software support if you need a new panel with detailed limits added.',
        ),

        h1('6. Settings the owner should configure once'),
        h3('Letterhead (appears on printed reports)'),
        bullet('Laboratory name', 'tips'),
        bullet('Tagline', 'tips'),
        bullet('Address, Phone, Email', 'tips'),
        bullet('ISO certification text', 'tips'),
        bullet('Medical lab technologist signature and lab incharge signature (both print on the report)', 'tips'),
        bullet('Currency symbol (default Rs) and tax percent', 'tips'),
        bullet('Report footer line', 'tips'),
        p('After editing, click Save letterhead.'),

        h3('Password'),
        p('Settings → Password → Current password + New password → Change password.'),

        h3('Backup (important)'),
        step(1, 'Open Settings → Backup.'),
        step(2, 'Click the backup button and save medilab-backup.sqlite to a USB drive or safe folder.'),
        p('Do this regularly so patient and result data are not lost if the PC fails.', { bold: true }),

        h1('7. Useful keyboard shortcuts'),
        bullet('Ctrl + N — New Order', 'bullets'),
        bullet('Ctrl + K or Ctrl + F — Search / command palette', 'bullets'),
        bullet('Ctrl + B — Collapse / expand left sidebar', 'bullets'),
        bullet('Ctrl + / — Shortcut help', 'bullets'),
        bullet('Esc — Close dialogs', 'bullets'),

        h1('8. Sign out'),
        step(1, 'At the bottom of the left sidebar, find the user chip (Laboratory Admin).'),
        step(2, 'Click the logout icon (or open the person menu if the sidebar is collapsed).'),
        step(3, 'You return to the Sign-in screen.'),

        h1('9. Quick checklist for staff'),
        bullet('Sign in with username + password (no PIN).', 'tips'),
        bullet('New Order → select tests → save.', 'tips'),
        bullet('Pending Samples → receive specimen.', 'tips'),
        bullet('Results Entry → fill all values → Preview / Print.', 'tips'),
        bullet('Billing → take payment.', 'tips'),
        bullet('Owner: change password, fill letterhead, take weekly backup.', 'tips'),

        h1('10. Support notes'),
        bullet('Software name: Fahad Medical Laboratory (desktop, Windows).', 'tips'),
        bullet('Default account: admin / admin123 — change immediately.', 'tips'),
        bullet('No internet required for daily work; data stays on this PC.', 'tips'),
        bullet('Printed reports use Settings letterhead and signature names.', 'tips'),
        bullet('For training or new custom test panels, contact your software provider.', 'tips'),

        new Paragraph({ spacing: { before: 400 }, children: [] }),
        new Paragraph({
          alignment: AlignmentType.CENTER,
          children: [
            new TextRun({
              text: 'End of user guide — Fahad Medical Laboratory',
              italics: true,
              size: 18,
              color: '64748B',
              font: 'Calibri',
            }),
          ],
        }),
        new Paragraph({
          alignment: AlignmentType.CENTER,
          spacing: { before: 60 },
          children: [
            new TextRun({
              text: 'Document prepared for client: Fahad Medical Laboratory',
              size: 18,
              color: '64748B',
              font: 'Calibri',
            }),
          ],
        }),
      ],
    },
  ],
});

Packer.toBuffer(doc).then((buffer) => {
  const out = path.join(__dirname, 'Fahad_Medical_Laboratory_User_Guide.docx');
  fs.writeFileSync(out, buffer);
  console.log('Wrote', out);
});
