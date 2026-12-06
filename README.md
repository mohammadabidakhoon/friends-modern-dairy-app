# Friends Modern Dairy Farming — Android APK Source Code (v4 Complete Edition)

Offline-first Flutter + SQLite application for daily dairy farm operations with **QR-code ear-tag camera scanning**, **batch A4 printable QR sheets**, **daily/monthly Profit & Loss analytics**, and **automated local push notifications**:
- **Daily & Monthly Profit & Loss (P&L) Analytics (`Finance` Tab):**
  - Calculates **Saleable Milk Revenue** (based on configurable ₹/Liter rate, automatically excluding antibiotic-withdrawal milk), **Feed & Ration Spend**, **Medicine/Vaccine Expenses**, **Net Farm Profit/Loss**, **Cost per Liter**, and **Feed Conversion Efficiency** across Today, Last 7 Days, This Month, and All-Time views.
- **Automated Local Push Notifications (`NotificationService`):**
  - Schedules on-device Android reminders (8:00 AM daily) with zero internet required:
    - **7 days & 1 day before** Expected Calving Dates (+280d) and Dry-Off Dates (+220d)
    - **On the exact date** for +21d Heat Check and +60d Pregnancy Diagnosis (PD)
    - **7 days & 1 day before** Vaccination / Deworming due dates
    - **Morning alert on the day** a cow's Antibiotic Milk Withdrawal ends (`Safe Milk Date`)
- **Batch A4 Ear-Tag QR PDF Generator (`pdf` + `printing`):** 3×5 grid (15 tags/page) with dashed cut lines and high error-correction QR codes.
- **QR Ear-Tag Camera Scanner (`mobile_scanner`):** Instant cow profile lookup on Home screen and hands-free Tag ID auto-fill in every form.
- **CSV Export:** One-tap export of all database tables for accounting or veterinary audits.

## How to Build the `.apk` File
1. Install **Flutter SDK** and **Android Studio** (or Android Command-Line Tools).
2. Extract this ZIP folder and open a terminal inside `friends_modern_dairy_app`.
3. Run:
   ```bash
   flutter create . --platforms=android
   flutter pub get
   flutter build apk --release
   ```
   *(Note: Ensure `POST_NOTIFICATIONS` and `SCHEDULE_EXACT_ALARM` permissions are accepted when prompted on Android 13+.)*
4. Your installable Android file will be generated at:
   `build/app/outputs/flutter-apk/app-release.apk`
