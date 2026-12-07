# AquaCare — Complete E-Commerce Water Purifier Ecosystem

Full-stack submission for **Califnco Round 1 Technical Assignment** (₹0 / Free-Tier Architecture).

## Architecture Overview
- **`mobile_app/`** — Flutter Android app (Customer & B2B Dealer roles, 52+ products, tap-to-zoom lightbox, Dark Mode, Referral credits, OpenStreetMap address picker, Razorpay Test Mode checkout, live Order History, Service Booking, FCM + Local Push Alerts, EmailJS & TextBee SMS hooks).
- **`admin_panel/`** — React + Vite Admin Console (Vercel-ready) with live Firestore sync for Orders, Dealer Approval (syncs live to `users/{uid}` & `dealers/{uid}`), Product CRUD + 1-click 52-product Firestore seeder, and Service Desk.
- **`automation/`** — Docker Compose stack with **n8n** + **WAHA** (`devlikeapro/waha`), daily 9 AM scheduled workflow using **Groq** (AI captions + hashtags), **Hugging Face FLUX.1-schnell** (AI product images), **ImgBB** (public hosting), **Meta Graph API** (Instagram publishing), and **WAHA** (WhatsApp Status bonus), plus a pre-filled 52-product Google Sheets CSV (`products_sheet_template.csv`).
- **`firebase/`** — Production-ready Firestore Security Rules (`firestore.rules`) and composite indexes (`firestore.indexes.json`).

## Free-Tier Integrations & Keys
1. **Firebase Auth & Firestore** (Spark Free Plan) — pre-configured for project `aquacare-70740`.
2. **Razorpay Test Mode** (`mobile_app/lib/config/app_config.dart`):
   - Paste your `rzp_test_...` key into `AppConfig.razorpayTestKey` to launch the native Razorpay Android SDK, or keep the default demo key to use the built-in interactive Razorpay Test Mode sheet.
3. **OpenStreetMap + Nominatim** (`flutter_map` + `latlong2`): 100% free alternative to Google Maps (zero credit card needed).
4. **EmailJS & TextBee SMS** (`mobile_app/lib/config/app_config.dart`): Paste your free EmailJS & TextBee keys to dispatch live confirmation emails and SMS.
5. **Admin Panel Deployment (Vercel)**:
   - Root directory: `project/AquaCare/admin_panel`
   - Build command: `npm run build`
   - Output directory: `dist`
   - Env var: `VITE_ADMIN_UID=61wIx9oM4ug6NoT1Ylcvwr6ft8w2`
