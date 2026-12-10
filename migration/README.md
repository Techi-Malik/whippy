# Supabase to Firebase migration

One-off, idempotent import of legacy Supabase `quote_requests` rows into the shared
Firestore `eventBookings` collection used by the Flutter app, admin dashboard and website.

## What it migrates

| Supabase `quote_requests` | Firestore `eventBookings` |
| --- | --- |
| `id` | document id (unchanged) |
| `customer_name`, `email`, `phone` | `userName`, `userEmail`, `userPhone` |
| `event_type`, `event_date`, `event_time` | `eventType`, `eventDate` (Timestamp), `eventTime` |
| `duration_minutes`, `guest_count` | `durationMinutes`, `numberOfPeople` |
| `location` | `location: { address, lat, lng }` |
| `budget_min`, `budget_max` | `budgetMin`, `budgetMax`, `budget` |
| `message` | `specialRequests` |
| `status: pending` | `pending` |
| `status: quote_sent/quoted` | `quoted` |
| `status: accepted` | `completed` + `quoteResponse: accepted` |
| `status: rejected` | `cancelled` + `quoteResponse: rejected` |
| `quoted_amount`, `quote_sent_at`, `admin_notes` | `adminQuote`, `quotedAt`, `adminNotes` |
| `created_at`, `updated_at` | `createdAt`, `updatedAt` |

Each imported booking also gets a `quote_status_history/migration_<id>` entry with actor
`migration`. Nothing is deleted from Supabase.

## Prerequisites

- Supabase service-role key (Project settings -> API). The anon key is not enough.
- A Firebase service account JSON key (Firebase console -> Project settings -> Service
  accounts -> Generate new private key).
- The migration does **not** import auth users or password hashes. Existing customers
  must use "forgot password" on the migrated apps to set a new password.

## Run

PowerShell:

```powershell
cd "D:\projects\Flutter Project\whippy bois\whippy-bois\migration"
npm install

$env:SUPABASE_URL="https://wmexcmzomlifzilzsihs.supabase.co"
$env:SUPABASE_SERVICE_ROLE_KEY="<service-role-key>"
$env:FIREBASE_SERVICE_ACCOUNT="C:\path\to\serviceAccount.json"

npm run dry-run   # prints a sample + counts, writes nothing
npm run migrate   # writes documents
```

The script is idempotent: documents whose id already exists in `eventBookings` are
skipped, so it is safe to re-run after a partial import.

## After migrating

1. Open Firebase console -> Firestore -> `eventBookings` and verify a handful of rows,
   including the `location` map and `createdAt` timestamps.
2. Run the admin dashboard and confirm the imported rows appear and realtime updates work.
3. Only after validation, decommission the Supabase project (and remove its keep-alive
   cron from the old repo).
