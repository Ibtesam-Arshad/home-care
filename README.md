# Home Care Mobile App (Flutter)

Cross-platform Flutter app for **Home Care**, a Pakistan healthcare appointment platform with separate Patient and PMDC-verified Doctor portals.

## Features
- **Patient Portal (4 Tabs):** Home (40-city searchable Pakistan selector, specialties, featured doctors), Doctor Search & Filters, Multi-Hospital Booking (pay-only-after-approval, 24h auto-expiry, 75%/25% patient cancel split), and Profile (Saved Doctors, optional password, live sync).
- **Doctor Onboarding & PMDC Gate:** Registration, real Camera/Gallery/PDF upload (`image_picker` + `file_picker`, 5 MB validation) persisted to Neon Object Storage, one-time PKR 5,000 fee (refundable on rejection), and live verification status polling.
- **Doctor Portal (5 Tabs):** Dashboard, Visits (Approve/Decline/Complete/No-Show/Cancel with 100% patient refund), Multi-Hospital Schedule CRUD, Weekly Earnings & IBAN Payouts (5% commission), and Profile.

## Live Cloud Environment
- **Backend API:** `https://home-care-api-31ja.onrender.com`
- **API Docs (Swagger):** `https://home-care-api-31ja.onrender.com/docs`
- **Admin Operations Panel:** `https://home-care-api-31ja.onrender.com/admin`

## Local Setup & Run
1. Install dependencies:
   ```powershell
   flutter pub get