# Receiptly UI Redesign Spec

Date: May 29, 2026  
Version: 1.0

## Overview

Redesign Receiptly's UI from default system-blue to a custom, branded experience with deep green accents, refined typography, semantic colors, and category-aware iconography.

---

## Design Tokens

### Color System (Semantic Colors)

Define all colors as asset colors in `Assets.xcassets` for automatic Dark Mode support.

| Token | Light | Dark | Usage |
|-------|-------|------|-------|
| `accentColor` | #0F6E56 | #4CAF8F | Primary interactive (buttons, icons, hero card) |
| `accentLightFill` | #E1F5EE | #1B5E47 | Light background for accent surfaces |
| `background` | #FAFAF8 | #121212 | Main app background (never pure white) |
| `surfaceCard` | #FFFFFF | #1E1E1E | Card/section backgrounds |
| `textPrimary` | #16161A | #FFFFFF | Primary text (default label color) |
| `textSecondary` | #6B6B70 | #A0A0A0 | Secondary text (captions, subtitles) |

### App-Wide Tint

- Set `UIView.tintColor` globally in `AppDelegate` to `accentColor` (#0F6E56)
- Remove all system-blue defaults from navigation items, buttons, etc.

### Spacing Grid

8pt base unit:
- **xs**: 4pt (tight spacing)
- **sm**: 8pt (standard)
- **md**: 16pt (section spacing)
- **lg**: 24pt (major section)
- **xl**: 32pt (top-level margins)

Define as constants in a `Spacing` struct or use layout margins (`layoutMarginsGuide`).

### Typography

- **Title**: `.title2` with `textPrimary` (bold, 22pt)
- **Body**: `.body` with `textPrimary` (16pt)
- **Caption**: `.caption1` with `textSecondary` (12pt)
- **Monospaced amounts**: `.monospacedDigitSystemFont(ofSize: 18, weight: .semibold)` for currency alignment

All text must use `adjustsFontForContentSizeCategory = true` for accessibility.

---

## Screen 1: Receipts List

### Layout

```
[Receipts]                                     [Share icon]
                       ← 16pt margin
┌─────────────────────────────────────────────┐
│  Total this month          $0.00             │  ← Plain white card (empty state)
└─────────────────────────────────────────────┘
                OR
┌─────────────────────────────────────────────┐
│ Total this month        $284.17              │  ← Accent-green hero card (with data)
│ (white text, monospaced)                    │
└─────────────────────────────────────────────┘

┌─────────────────────────────────────────────┐
│ [🚗] Shell                    $52.40         │  ← Receipt row
│     Fuel · May 27                            │
└─────────────────────────────────────────────┘

        ... more receipt rows ...

                                          [+]  ← Floating action button (accent green)
```

### Components

#### **Page Title**
- Text: "Receipts" (`.title2`, `.textPrimary`)
- Position: Left-aligned in navigation bar (large title if `.largeTitleDisplayMode = .always`)
- Margin: 16pt from left edge

#### **Total Summary Card**
- Style: Rounded rectangle (16pt corner radius)
- Empty state: Plain white (`surfaceCard`), subtle border or shadow
- With data: Solid accent-green background (`accentColor`)
- Content: Flex layout with label (left) and amount (right)
  - Label: "Total this month" (`.body`, `textSecondary` for empty, white for filled)
  - Amount: monospaced, large font (18pt semibold), white text when filled
- Padding: 16pt (md spacing)
- Margin: 16pt top, 16pt left/right

#### **Receipt Rows**
Each row is a table cell with:
- **Leading:** Category icon tile (40×40pt, 8pt corner radius)
  - Background: Category-specific light tint (e.g., `#FFF3E0` for fuel, `#E8F5E9` for meals)
  - Icon: SF Symbol (12pt, category color)
  - Examples:
    - Fuel: 🚗 `fuelpump.fill` (orange/amber)
    - Meals: 🍽️ `cup.and.saucer.fill` (green)
    - Office: 📦 `building.2.fill` (blue)
    - Supplies: 🛒 `bag.fill` (red/pink)
    - Travel: ✈️ `airplane` (cyan)
    - Lodging: 🏨 `building.fill` (purple)
    - Groceries: 🛍️ `cart.fill` (green-yellow)
    - Entertainment: 🎭 `theatermasks.fill` (indigo)
    - Other: 📄 `receipt.fill` (gray)

- **Middle:** Merchant + metadata
  - Title: Merchant name (`.body`, bold, `textPrimary`)
  - Subtitle: "Category · Date" (`.caption1`, `textSecondary`)
  - Example: "Meals · May 26"

- **Trailing:** Amount (right-aligned, monospaced, 16pt, `textPrimary`)

- **Spacing:** 12pt between icon and text, 12pt right margin

- **Swipe:** Delete with red destructive action

#### **Share/Export Control**
- Position: Top-right corner (in navigation bar)
- Icon: `square.and.arrow.up`
- **Hidden when zero receipts**
- Visible only if `receipts.count > 0`

#### **Floating Action Button (FAB)**
- Position: Bottom-right corner (16pt from bottom, 16pt from right edge)
- Style: Circle (56pt diameter), accent green background, white "+" icon
- Press animation: Slightly scale down (0.95) on tap, then return
- Action: Trigger add/scan flow
- Safe area bottom margin: 16pt + safe area inset

---

## Screen 2: Empty State (No Receipts)

Replaces the boring two-line gray text.

### Layout

```
[Receipts]

        ┌─────────────────────┐
        │        [📄]         │  ← Rounded square (80×80pt), accent-light background
        │                     │
        └─────────────────────┘

     No receipts yet
(supporting copy explaining what to do)

┌─────────────────────────────────────────┐
│         📷 Scan a receipt              │  ← Primary button (accent green, white text)
└─────────────────────────────────────────┘

         Enter manually                     ← Secondary link (accent text, no background)
```

### Components

#### **Icon Container**
- Shape: Rounded square (80×80pt, 16pt corner radius)
- Background: `accentLightFill` (#E1F5EE)
- Icon: `receipt.viewfinder` or `doc.viewfinder` (24pt, accent color)
- Centered in view with generous top padding (80pt from safe area)

#### **Headline**
- Text: "No receipts yet"
- Font: `.title2`, `textPrimary`
- Alignment: Center
- Margin: 20pt top from icon

#### **Supporting Copy**
- Text: "Snap a photo and Receiptly reads the total for you."
- Font: `.body`, `textSecondary`
- Alignment: Center
- Max width: 280pt
- Margin: 8pt top from headline

#### **Primary Button ("Scan a receipt")**
- Style: Solid accent-green, white text, 44pt min height
- Icon + text: 📷 (left) + "Scan a receipt" (center)
- Corner radius: 12pt
- Font: `.body`, semibold, white
- Margins: 32pt top from copy, 24pt left/right
- Press animation: Scale 0.95, haptic feedback (light)

#### **Secondary Link ("Enter manually")**
- Style: No background, accent-green text
- Font: `.body`, accent color
- Alignment: Center
- Margin: 16pt top from primary button
- Press: Light haptic, subtle underline on tap

---

## Screen 3: Add / Manual Entry Form

### Layout

```
[Edit Receipt]  [Cancel]                       [Save]

Grouped sections:
┌──────────────────────────┐
│ Merchant name            │  ← Field with label above
│ [___________________]    │
└──────────────────────────┘

┌──────────────────────────┐
│ Amount                   │
│ [___________________]    │
└──────────────────────────┘

┌──────────────────────────┐
│ Date                     │
│ [___________________]    │
└──────────────────────────┘

┌──────────────────────────┐
│ Category                 │
│ [___ (dropdown) ___]     │
└──────────────────────────┘

────────────────────────────  ← Sticky divider
│ Total: $52.40              │  ← Monospaced
│ [Save]                     │  ← Primary button (full width, 44pt)
────────────────────────────
```

### Components

#### **Page Title**
- "Add Receipt" (new) or "Edit Receipt" (existing)
- Navigation bar with:
  - Left: "Cancel" button (text, accent color)
  - Right: None (save is in sticky footer)

#### **Form Sections**
Use `UITableView(style: .insetGrouped)` or a scroll view with sections.

Each field:
- **Label:** Above field (`.caption1`, semibold, `textPrimary`), left-aligned
- **Input:** Rounded border field (12pt corner radius, 1pt border, `#E5E5E5`)
- **Padding:** 12pt label-to-field, 16pt between sections
- **Focus state:** Border highlights to accent color

#### **Merchant Field**
- Placeholder: "e.g., Starbucks"
- Keyboard: Default
- Validation: Required; if empty, show subtle red border + icon (⚠️)

#### **Amount Field**
- Placeholder: "0.00"
- Keyboard: Decimal pad
- Format: Right-aligned, monospaced font
- Validation: Required, > 0; if invalid, show warning tint + icon (⚠️)

#### **Date Field**
- Display: Date picker (compact inline or popup)
- Default: Today's date
- No validation warning needed

#### **Category Dropdown**
- Button style: Accent-tinted background (light), rounded (12pt)
- Text: Current selection or "Select a category"
- Icon: Chevron right
- Action: Present a menu or modal picker

#### **Uncertainty Indicators**
If OCR was unsure about a field (parsed value has low confidence):
- Show an orange/warning background tint (#FFF3E0 or similar)
- Add a small icon (⚠️ `exclamationmark.circle.fill`, 12pt, orange)
- Tooltip: "OCR wasn't confident about this field — please review."

#### **Sticky Bottom Bar**
- Position: Docked to bottom safe area
- Background: System material (`.systemBackground` with slight shadow)
- Content:
  - Left: "Total: $XX.XX" (monospaced, `.body`, `textPrimary`)
  - Right: "Save" button (primary style, 44pt height, full-width minus margins)
- Border top: Subtle divider (1pt, `#E5E5E5`)
- Padding: 12pt all sides

#### **Primary Button**
- Text: "Save"
- Style: Solid accent green, white text, 44pt min height
- Enabled only when: merchant is non-blank AND amount > 0
- Disabled state: 50% opacity
- Press animation: Scale 0.95, haptic on success
- On save: Haptic feedback (medium success pulse)

---

## Global Rules

### Dark Mode
- All semantic colors must have light/dark variants in `Assets.xcassets`
- Test on iOS 17.5 simulator with:
  - Light mode (default)
  - Dark mode (appearance: dark)
- No hardcoded hex values in code; only use asset colors

### Dynamic Type
- Test at maximum accessibility size (A11y settings → Text Size → Larger Accessibility Sizes)
- Ensure no layout breaks at largest size
- Never disable `adjustsFontForContentSizeCategory`

### Haptic Feedback
- **Light**: On form field focus
- **Success (medium)**: On successful save
- **Light**: On capture completion

### Animations
- Primary button: Scale 0.95 on press, 0.2s, ease-out
- Swipe to delete: Standard iOS animation
- Form field focus: Subtle color transition (0.15s)

### Empty States
- **Empty list**: Show custom empty state UI (screen 2)
- **Processing**: Show activity indicator with "Reading receipt..." message
- **OCR error**: Pre-fill form with empty fields, explain in a banner

### State Transitions
- When adding first receipt: Empty state → Processing → Review form → Saved list (with data)
- When deleting all receipts: List with data → Empty state
- Edit existing: List → Review form (pre-filled)

---

## Implementation Checklist

- [ ] Define colors in `Assets.xcassets` as semantic colors
- [ ] Set app-wide tint in `AppDelegate`
- [ ] Create `Spacing` struct or use layout constants
- [ ] Create `CategoryIcon` helper for icon tiles
- [ ] Update `ReceiptListViewController`:
  - [ ] Redesign total summary card (empty vs. filled states)
  - [ ] Add FAB with fixed positioning
  - [ ] Hide export button when zero receipts
  - [ ] Update receipt cell with icon + metadata layout
  - [ ] Implement empty state screen
- [ ] Update `ScanReviewViewController`:
  - [ ] Grouped form layout
  - [ ] Add uncertainty indicators (warning tint + icon)
  - [ ] Add sticky bottom bar with total + save button
- [ ] Test Dark Mode and Dynamic Type
- [ ] Capture screenshots of all three screens
- [ ] Update README with new screenshots

---

## Color Reference

| Category | Icon | Light BG | Icon Color |
|----------|------|----------|-----------|
| Fuel | `fuelpump.fill` | #FFF3E0 | #FF9800 |
| Meals | `cup.and.saucer.fill` | #E8F5E9 | #4CAF50 |
| Office | `building.2.fill` | #E3F2FD | #2196F3 |
| Supplies | `bag.fill` | #FCE4EC | #E91E63 |
| Travel | `airplane` | #E0F2F1 | #009688 |
| Lodging | `building.fill` | #F3E5F5 | #9C27B0 |
| Groceries | `cart.fill` | #FFFDE7 | #CDDC39 |
| Entertainment | `theatermasks.fill` | #F0F4C3 | #673AB7 |
| Other | `receipt.fill` | #F5F5F5 | #9E9E9E |

---

End of Design Spec
