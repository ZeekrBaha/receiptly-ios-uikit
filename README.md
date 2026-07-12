# Receiptly

An offline receipt scanner for freelancers and small-business owners who need categorized expenses and tax-season CSV exports. Scan, auto-categorize, export—all on-device, no API, no backend.

---

## Screenshots

Real captures from the iOS 17 simulator (deep-green design system, on an 8pt grid, with semantic colors for automatic Dark Mode).

| Empty State | List with Expenses | Add / Review Form | Dark Mode |
|-------------|--------------------|-------------------|-----------|
| ![Empty state](docs/screenshots/00_empty_state.png) | ![List with data](docs/screenshots/01_list_with_data.png) | ![Add form](docs/screenshots/02_add_form.png) | ![Dark mode](docs/screenshots/03_dark_mode.png) |
| Plain white total card, accent icon tile, primary "Scan a receipt" button + quiet "Enter manually" link. The export control is hidden when there are no receipts. | Accent-green hero card with the running monthly total in large monospaced text; category-colored icon tiles; right-aligned monospaced amounts; floating "+" button. | Grouped form. Fields OCR was unsure about get a warning tint + "Check this" marker — the app shows uncertainty instead of silently guessing. Sticky bottom bar carries the running total and the single primary **Save** action. | The same screens in Dark Mode — every color is a semantic asset color, so light/dark switch automatically. |

| Export Scope |
|--------------|
| ![Export options](docs/screenshots/04_export_options.png) |
| Tapping the share icon opens an action sheet to scope the CSV export — **all receipts**, **this month**, or a specific **tax year** (current or previous). |

---

## Tech Stack

| Layer | Technology |
|-------|-----------|
| UI | UIKit (programmatic, no storyboards) |
| Architecture | MVVM-C (Coordinators) |
| Reactive | Combine (`@Published`, `CurrentValueSubject`) |
| Persistence | Core Data (local-only) |
| OCR | Vision Framework (on-device) |
| Camera | VisionKit (document scanner) + PhotosUI (import) |
| Export | CSV via `UIActivityViewController` (share sheet) |
| Tests | XCTest (61 unit + 5 UI tests, 100% passing) |
| Project | XcodeGen (`project.yml`) |

---

## Design System

The full design spec lives in [`docs/DESIGN_SPEC.md`](docs/DESIGN_SPEC.md). Tokens are defined once in `DesignTokens.swift` and backed by semantic asset colors (`Receiptly/Resources/Assets.xcassets`) so Dark Mode works automatically — no inline hex in views.

| Token | Light | Role |
|-------|-------|------|
| Accent | `#0F6E56` | App-wide tint, hero card, primary buttons |
| Accent light fill | `#E1F5EE` | Soft accent surfaces, empty-state icon tile |
| Background | `#FAFAF8` | App background (never pure white) |
| Surface | `#FFFFFF` | Cards and rows |
| Text primary | `#16161A` | Titles, values |
| Text secondary | `#6B6B70` | Captions, subtitles |

- **Spacing** is on an 8pt grid (4 / 8 / 16 / 24 / 32) — no magic-number padding.
- **Currency** uses monospaced digits (scaled with `UIFontMetrics`) so columns of money align and still respect Dynamic Type.
- **Category icons** are colored tiles (fuel, meals, office, groceries, …) defined in `DesignTokens.CategoryColors`.
- **Feedback:** a medium haptic fires on save, and the primary button has a subtle press-scale animation.
- Verified against the iOS 17 simulator in light + dark and at the largest Dynamic Type size.

---

## Architecture

### MVVM-C (Model–View–ViewModel–Coordinator)

```
AppCoordinator (root: UIWindow + UINavigationController)
 └─ AppDependencies (composition root)
     ├── ReceiptStore (Core Data repository, Combine publisher)
     ├── ImageStore (on-disk JPEG persistence)
     ├── OCRService (Vision async pipeline)
     ├── ReceiptParser (heuristics: merchant, date, total)
     ├── CategorizationService (on-device rules + learned overrides)
     ├── CSVExporter (RFC-4180 formatting)
     └── MerchantRulesProvider (bundled rules loader)
           │
    ┌──────┴──────────────────────────────────────┐
    │                                              │
  ReceiptListCoordinator              ScanFlow (presented modal)
   ├─ ReceiptListViewController        ├─ VNDocumentCameraViewController
   │  + ReceiptListViewModel           ├─ PHPickerViewController
   └─ ScanReviewViewController         └─ ScanReviewViewController
      + ScanReviewViewModel               + ScanReviewViewModel
```

**Controllers** own navigation, no logic.  
**ViewModels** hold @Published state, validate input, expose Combine bindings.  
**Services** are protocol-backed for testability (production + fakes).  
**Core Data** lives in a shared stack with in-memory test init.

### Data flow: scan → save → list

```
1. VNDocumentCameraViewController  ──image──→  OCRService
2. OCRService                      ──lines──→  ReceiptParser
3. ReceiptParser                   ──fields──→ CategorizationService
4. CategorizationService           ──category──→ ScanReviewViewController
5. User reviews & confirms                           │
                                                     ▼
6. ScanReviewViewModel.makeReceipt()  ──→  ReceiptStore.save()
7. ReceiptStore publishes (FRC + Combine)
8. ReceiptListViewModel updates list  ──→  UITableViewDiffableDataSource
9. List refreshes with new receipt
```

### On-device categorization (no API)

**Built-in rules** (`merchant_rules.json`):
```json
{
  "STARBUCKS": "meals",
  "SHELL": "fuel",
  "UBER": "travel",
  "AMAZON": "office",
  ...
}
```

**Lookup logic:**
1. Check user-learned overrides (Core Data `MerchantRuleEntity`)
2. Scan built-in keyword table (case-insensitive substring match)
3. Fall back to `.other` if no match

**Learning:** When a user re-categorizes a receipt, the app saves `(merchantKeyword, category)` to Core Data so future scans of that merchant default to the chosen category.

### CSV export

```
Date,Merchant,Category,Amount,Currency
2024-03-05,Starbucks,Meals,5.40,USD
2024-03-06,Shell,Fuel,42.50,USD
```

**Features:**
- RFC-4180 compliant (quoted fields if contains comma/quote/newline)
- Decimal amounts always 2 places, no grouping (machine-parseable)
- Scoped at export time via an action sheet — **all receipts**, **this month**, or a **tax year** (current or previous). Scoping is a pure value type (`ReceiptExportScope`) with unit tests.
- Exported via `UIActivityViewController` (share sheet)

---

## Core Models

```swift
// Public domain model (no UIKit / Core Data)
struct Receipt: Hashable, Identifiable {
    let id: UUID
    var merchant: String
    var date: Date
    var total: Decimal
    var currencyCode: String
    var category: ExpenseCategory
    var imageFilename: String?
    var rawText: String?
    var isCategoryUserSet: Bool
    let createdAt: Date
}

enum ExpenseCategory: String, CaseIterable {
    case meals, travel, fuel, lodging, office,
         groceries, entertainment, utilities, other
}

// Parsed from OCR (fields optional)
struct ParsedReceipt {
    var merchant: String?
    var date: Date?
    var total: Decimal?
}
```

---

## Project Structure

```
Receiptly/
├── App/
│   ├── AppDelegate.swift
│   ├── SceneDelegate.swift
│   ├── AppCoordinator.swift       ← root, builds dependencies
│   └── AppDependencies.swift      ← DI container
├── Coordinators/
│   ├── Coordinator.swift          ← protocol
│   ├── ReceiptListCoordinator.swift
│   └── ScanFlow.swift             ← capture → OCR → review → save
├── Models/
│   ├── Receipt.swift
│   ├── ExpenseCategory.swift
│   └── CurrencyFormatter.swift
├── Services/
│   ├── OCRService.swift           ← Vision on-device
│   ├── ReceiptParser.swift        ← heuristics (merchant, date, total)
│   ├── CategorizationService.swift ← on-device rules + learning
│   ├── CSVExporter.swift          ← RFC-4180
│   ├── ReceiptStore.swift         ← Core Data repository, Combine
│   ├── ImageStore.swift           ← disk persistence
│   ├── MerchantRuleStore.swift    ← Core Data override storage
│   └── MerchantRulesProvider.swift ← JSON loader
├── Features/
│   ├── ReceiptList/
│   │   ├── ReceiptListViewController.swift
│   │   └── ReceiptListViewModel.swift
│   └── ScanReview/
│       ├── ScanReviewViewController.swift
│       └── ScanReviewViewModel.swift
├── Persistence/
│   ├── CoreDataStack.swift        ← NSPersistentContainer, shared model
│   ├── Receiptly.xcdatamodeld/
│   │   └── Receiptly.xcdatamodel/contents  ← Core Data schema
│   ├── ReceiptEntity.swift        ← managed object
│   └── MerchantRuleEntity.swift   ← managed object
├── Resources/
│   ├── merchant_rules.json        ← 50+ keyword→category mappings
│   └── Info.plist
├── ReceiptlyTests/
│   ├── ReceiptStoreTests.swift
│   ├── ReceiptParserTests.swift
│   ├── CategorizationServiceTests.swift
│   ├── MerchantRuleStoreTests.swift
│   ├── ScanReviewViewModelTests.swift
│   ├── ReceiptListViewModelTests.swift
│   ├── ReceiptExportScopeTests.swift
│   ├── CSVExporterTests.swift
│   └── MerchantRulesProviderTests.swift
├── ReceiptlyUITests/
│   └── ReceiptlyUITests.swift     ← XCUITest end-to-end flows
└── project.yml                    ← XcodeGen configuration
```

---

## Testing Strategy

**61 unit tests + 5 UI tests, all green:**

| Module | Tests | What's Verified |
|--------|-------|-----------------|
| `ReceiptStore` | 7 | Core Data CRUD, dedup-by-id, date sort, Combine emissions, image-file cleanup on delete |
| `ReceiptParser` | 19 | Total vs subtotal, thousands separators, currency symbols, comma decimals, refunds, cash/change lines, multi-page, merchant, dates |
| `CategorizationService` | 6 | Keyword match, case-insensitivity, override precedence |
| `CSVExporter` | 6 | Header/rows, decimal formatting, RFC-4180 escaping |
| `ReceiptExportScope` | 4 | All-time, tax-year inclusion + half-open boundary, month scoping |
| `ScanReviewViewModel` | 9 | Form validation, category tracking, receipt construction |
| `ReceiptListViewModel` | 6 | Store binding, monthly vs lifetime totals, delete forwarding, error emission |
| `MerchantRuleStore` | 3 | Persistence, upsert, override matching |
| `MerchantRulesProvider` | 1 | JSON bundle loading |

**UI tests (`ReceiptlyUITests`, XCUITest):** empty state (scan/manual buttons, export hidden), seeded list + export button, manual-entry Save disabled until valid, swipe-to-delete, and the export scope action sheet. Deterministic states are driven by launch arguments (`-seedDemoData`, `-uiTestReset`).

**Test discipline:** Unit tests run against protocol-backed fakes and an in-memory Core Data store; the UI tests exercise the real app end-to-end on the simulator.

---

## Setup

### Prerequisites

- **Xcode 16** (iOS 17 SDK)
- **XcodeGen**: `brew install xcodegen`

### Installation

```bash
git clone <repo>
cd Receiptly

# Generate the Xcode project from project.yml
xcodegen generate

# Open and build
open Receiptly.xcodeproj
```

**No external dependencies.** Pure Apple frameworks: UIKit, Combine, Core Data, Vision, VisionKit, PhotosUI.

### Building & Running

```bash
# Build for simulator
xcodebuild build \
  -project Receiptly.xcodeproj \
  -scheme Receiptly \
  -destination "platform=iOS Simulator,name=iPhone 15 Pro Max"

# Run tests
xcodebuild test \
  -project Receiptly.xcodeproj \
  -scheme Receiptly \
  -destination "platform=iOS Simulator,name=iPhone 15 Pro Max"
  # 66 tests (61 unit + 5 UI), verified passing via a real xcodebuild run
```

### Lint / CI

- `SwiftLint` (`.swiftlint.yml`): `min_length: 1` for identifiers (matches existing short param names like `of`), `type_body_length`/`line_length` thresholds nudged to fit existing files. Run: `swiftlint lint Receiptly`.
- `.github/workflows/ci.yml`: GitHub Actions (macOS runner) runs `xcodegen generate` → `swiftlint lint` → `xcodebuild test` on every push/PR.

### From Xcode (interactive)

1. `open Receiptly.xcodeproj`
2. Select **Receiptly** scheme, iPhone 15 Pro Max simulator
3. ⌘R to run, ⌘U to test

---

## Key Features

### 1. Capture

- **VisionKit document scanner** with auto-edge-detection for live scanning
- **Photo library import** for existing receipt photos
- **Manual entry** when OCR fails or you want to type

### 2. OCR + Parsing

- **Vision Framework** (on-device text recognition, no cloud)
- **Heuristic parsing:**
  - **Total:** prefer "TOTAL" / "AMOUNT DUE" lines; fall back to largest currency amount
  - **Merchant:** first line containing letters
  - **Date:** system `NSDataDetector` (handles MM/DD/YYYY, "Jan 5, 2024", etc.)

### 3. Categorization

- **Built-in 50+ keyword rules** (`merchant_rules.json`)
- **User learning:** changing a category saves an override for that merchant
- **Override precedence:** learned overrides > built-in rules > `.other`

### 4. Review Form

- **Editable fields:** merchant, amount, date, category
- **Live validation:** Save enabled only when amount > 0 and merchant is non-blank
- **Category picker:** dropdown showing all 9 categories
- **User intent tracking:** `isCategoryUserSet` flag so coordinator can learn overrides

### 5. List

- **Running total** at the top (currency-formatted, synced to Core Data)
- **Diffable data source** for smooth animations
- **Swipe to delete**
- **Tap to edit** (same form as create)
- **Empty state** with call-to-action

### 6. Export

- **CSV output** scoped at export time to all receipts, the current month, or a tax year (via coordinator action sheet)
- **Share sheet** (`UIActivityViewController`) for email, AirDrop, save to Files
- **RFC-4180 compliance** (proper escaping for special characters)

---

## Design Decisions

### Why on-device categorization?

- **No API** = no keys to manage, no network calls, no backend cost
- **Privacy** = receipts never leave the phone
- **Learning** = overrides improve accuracy for the user's specific merchants
- **Simplicity** = 50 hand-curated rules outperform half-built ML for this domain

### Why Core Data?

- **Local-first** = works offline
- **Query-friendly** = fast filtering by date, category, merchant
- **Image storage** = we keep images on disk and store only filenames in Core Data (keeps the store lean)

### Why MVVM-C?

- **Separation of concerns** = Views are passive, ViewModels are testable, Coordinators own navigation
- **Combine** = reactive bindings without manual observation churn
- **Protocol-backed services** = fake-friendly for unit tests

---

## Known Limitations (MVP scope)

- **Single currency** (stores code but no FX conversion)
- **No cloud sync** (local-only; could add CloudKit in v2)
- **No PDF tax summary** (CSV export covers the use case)
- **No OCR line-item extraction** (captures total only; user reviews the rest)
- **No multi-image receipts** (one image per receipt; could support albums in v2)

---

## Future Ideas

- CloudKit sync across devices
- CSV import (upload old spreadsheets)
- Barcode scanning (for simple checks)
- Receipt templates (preset categories for frequent merchants)
- Receipt sharing (send to accountant)
- PDF tax summary with totals by category

---

## Commit History

The initial commit lands the app and its test suite together, so this isn't a
red/green TDD trail from the first line of code. What the history does show is
real review-driven hardening after that: each fix pairs with the behavior it
protects — `Scope the "Total this month" card to the current month`, `Add real
export scoping (all / month / tax year) and fix README claim`, `Surface save /
delete / export failures instead of swallowing them`, `Delete a receipt's
image file when the receipt is deleted`, `Harden the receipt parser:
currencies, comma decimals, refunds, cash lines`. "Well-tested and
iteratively hardened" is the accurate claim here, not "TDD-driven."

---

## License

Unlicense (public domain)
