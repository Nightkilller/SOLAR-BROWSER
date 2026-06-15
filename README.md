<p align="center">
  <img src="logo.png" alt="Solar Browser Logo" width="220" height="220" />
</p>

<h1 align="center">Solar Browser ☀</h1>

<p align="center">
  A premium, high-contrast, privacy-focused mobile web browser built using <b>Flutter</b> and <b>Dart</b>. It incorporates profile isolation, localized notes, account integration, and biometric tab locking.
</p>

---

## 🌟 Key Features

*   **Premium Visuals & Dual-Theme:** A highly polished default Light Theme with elegant indigo and violet color accents. Fully styled transitions and shadows.
*   **Dynamic Space Optimization:** Carefully aligned components, optimized spacing, and circular card-based quick shortcuts to maximize screen utilization.
*   **Tab Locking & Security:** Secure specific tabs with biometric authentication (`local_auth`) to protect private browsing sessions.
*   **Gmail & Multi-Profile Integration:** Create separated profiles (e.g., Work, Personal) with custom brand colors, isolated history, and set a unique Gmail ID for each profile.
*   **Built-in Notes App:** Manage notes locally with a dedicated editor accessible via `solar://notes`.
*   **Action Sheet Menu & Navigation:** Redesigned 4-column quick settings/actions sheet (Share, Bookmark, Find in Page, Downloads, Settings).
*   **Solid & High Contrast controls:** Replaced all transparent and blurred elements with solid containers to enhance usability during typing and browsing.

---

## 🛠️ Technical Stack

*   **Core SDK:** Flutter & Dart
*   **State Management:** Flutter Riverpod (`flutter_riverpod`)
*   **Engine:** Flutter InAppWebView (`flutter_inappwebview`)
*   **Database:** SQLite (`sqflite`) for profile settings, notes, bookmarks, and history
*   **Security:** Local Authentication (`local_auth`) for biometric tab locks

---

## 📂 Project Architecture

```
lib/
├── browser/
│   ├── providers/     # Tab and search state controllers
│   ├── views/         # main screens (browser, settings, webview tabs)
│   └── widgets/       # tab switchers, menus, profile sheets
├── core/
│   └── theme/         # Light and Dark theme configs
├── database/          # SQLite database helper and migrations
├── models/            # Browser tab, profile, and history models
├── notes/             # Built-in notes database and views
├── profiles/          # Profile provider and models
└── widgets/           # Global shared UI elements (SolarLogo, GlowingOrb)
```

---

## 🚀 How to Run

### Prerequisites
1. Install [Flutter SDK](https://flutter.dev/docs/get-started/install).
2. Configure Android SDK / Xcode for simulation or physical device runs.

### Setup and Running
1. Clone the repository:
   ```bash
   git clone https://github.com/Nightkilller/SOLAR-BROWSER.git
   cd SOLAR-BROWSER
   ```
2. Retrieve packages:
   ```bash
   flutter pub get
   ```
3. Run the project in debug mode:
   ```bash
   flutter run
   ```

---

## 🔒 Security & Privacy Notice
All browser state, bookmarks, notes, and profile configurations are kept **strictly local** on your device using a local SQLite database. No credentials, web history, or profile settings are transmitted over the cloud.

---

## 📝 License
This project is private and proprietary. All rights reserved.
