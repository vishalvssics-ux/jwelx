# Jwelx Backend (`jwelx_backend`)

Node.js + Express + MongoDB (Mongoose) REST API backend built for the **CaratLens / Jwelx** Flutter application.

## Setup & Run

```bash
cd jwelx_backend
npm install
# Configure MONGO_URI and JWT_SECRET in .env
npm run seed   # Optional: seeds demo dealer (elena@vance-estate.co.uk / Password123)
npm start      # Runs node server.js on http://localhost:5000
```

## API Routes Overview

### Health
- `GET /` — API overview
- `GET /api/health` — Server and MongoDB status

### Authentication (`/api/auth`)
- `POST /api/auth/register` — Register dealer (`fullName`, `businessName`, `email`, `password`, `agreeTerms`)
- `POST /api/auth/login` — Sign in with email & password (returns JWT)
- `POST /api/auth/biometric-login` — Sign in using biometrics (`email`, optional `biometricDeviceKey`)
- `POST /api/auth/verify-email` — Verify 6-digit email OTP (`email`, `otp`)
- `POST /api/auth/resend-otp` — Resend 6-digit email OTP (`email`)
- `PUT /api/auth/change-email` — Update email and re-issue OTP (`currentEmail`, `newEmail`)
- `POST /api/auth/forgot-password` — Send 6-digit password reset code (`email`)
- `POST /api/auth/verify-reset-otp` — Verify 6-digit password recovery code (`email`, `otp`)
- `POST /api/auth/reset-password` — Reset password using OTP (`email`, `otp`, `newPassword`)
- `GET /api/auth/me` — Verify active JWT session & return current dealer profile (Bearer token required)
- `POST /api/auth/logout` — Log out & return vault sync status (Bearer token required)

### Profile Management (`/api/profile`, Bearer token required)
- `GET /api/profile` — Get dealer profile & vault sync status
- `PUT /api/profile` — Update `fullName`, `businessName`, `email`, `phone`
- `PUT /api/profile/password` — Update password (`currentPassword`, `newPassword`)
- `PATCH /api/profile/biometric` — Toggle biometric unlock (`biometricEnabled`)

### Dashboard (`/api/dashboard`, Bearer token required)
- `GET /api/dashboard` — Aggregated vault stats (`totalPieces`, `addedThisWeek`, `vaultValuation`, `verifiedPercentage`), low-stock alert summary, and recently added pieces

### Jewellery Vault (`/api/jewellery`, Bearer token required)
- `GET /api/jewellery` — List vault pieces (`?q=`, `?metal=`, `?category=`, `?page=`, `?limit=`)
- `GET /api/jewellery/recent` — Recently added pieces grouped by `TODAY` / `YESTERDAY` / `EARLIER` (`?q=`)
- `GET /api/jewellery/:id` — Get piece appraisal details
- `POST /api/jewellery` — Save a piece to vault (JSON or `multipart/form-data` with `image`)
- `PUT /api/jewellery/:id` — Update a vault piece
- `DELETE /api/jewellery/:id` — Delete a vault piece

### Low Stock Inventory (`/api/stock`, Bearer token required)
- `GET /api/stock` — List stock SKUs (`?filter=critical|low|gold18k`, `?metal=`, `?q=`)
- `GET /api/stock/low` — Low & Critical stock alerts with summary counts (`?filter=all|critical|gold18k`)
- `GET /api/stock/:id` — Get single stock SKU
- `POST /api/stock` — Create a stock SKU
- `PUT /api/stock/:id` — Update a stock SKU
- `PATCH /api/stock/:id/restock` — Increment stock quantity (`{ quantity }`)
- `PATCH /api/stock/:id/sell` — Record sale & decrement stock (`{ quantity }`)
- `DELETE /api/stock/:id` — Delete a stock SKU

### AI Scanning & Identification (`/api/scans`, Bearer token required)
- `POST /api/scans/upload` — Upload jewellery image (`multipart/form-data` field `image`, or JSON `imageUrl`) and run AI appraisal
- `POST /api/scans/analyze` — Run AI appraisal from an image URL
- `GET /api/scans` — List scan history
- `GET /api/scans/:id` — Get scan status & AI appraisal breakdown
- `PATCH /api/scans/:id/cancel` — Cancel a scan
- `POST /api/scans/:id/save-to-vault` — Save scan result as a `JewelleryItem` (and optionally restock a `stockItemId`)

### Support (`/api/support`)
- `POST /api/support` — Submit a support ticket (`email`, `subject`, `message`)
- `GET /api/support` — List support tickets (`?email=`)
