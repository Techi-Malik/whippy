/* eslint-disable no-console */

const fs = require('fs')
const path = require('path')
const admin = require('firebase-admin')

const SUPABASE_URL = process.env.SUPABASE_URL
const SUPABASE_SERVICE_ROLE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY
const PAGE_SIZE = 500
const BATCH_LIMIT = 400

const args = new Set(process.argv.slice(2))
const DRY_RUN = args.has('--dry-run')

function fail(message) {
  console.error(`\n[error] ${message}\n`)
  process.exit(1)
}

if (!SUPABASE_URL) fail('Set SUPABASE_URL (e.g. https://xxxx.supabase.co).')
if (!SUPABASE_SERVICE_ROLE_KEY) fail('Set SUPABASE_SERVICE_ROLE_KEY. Run this only with a service-role key.')

function initFirebase() {
  if (process.env.FIREBASE_SERVICE_ACCOUNT_JSON) {
    const credential = admin.credential.cert(JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT_JSON))
    admin.initializeApp({ credential })
    return
  }

  const keyPath =
    process.env.FIREBASE_SERVICE_ACCOUNT ||
    process.env.GOOGLE_APPLICATION_CREDENTIALS

  if (keyPath) {
    const resolved = path.resolve(keyPath)
    if (!fs.existsSync(resolved)) fail(`Service account file not found at ${resolved}`)
    admin.initializeApp({ credential: admin.credential.cert(require(resolved)) })
    return
  }

  admin.initializeApp({ credential: admin.credential.applicationDefault() })
}

initFirebase()
const db = admin.firestore()

function randomHex(length) {
  const { randomBytes } = require('crypto')
  return randomBytes(length).toString('hex')
}

function generateResponseToken() {
  return `${randomHex(24)}${Date.now().toString(36)}`
}

function makeReferenceId(row) {
  if (row.reference_id) return String(row.reference_id)
  const raw = String(row.id || '')
  const suffix = raw.replace(/[^a-zA-Z0-9]/g, '').slice(0, 6).toUpperCase()
  const year = new Date(row.created_at || Date.now()).getFullYear()
  return `WB-${year}-${suffix || randomHex(3).toUpperCase()}`
}

function toDate(value) {
  if (!value) return null
  if (typeof value?.toDate === 'function') return value.toDate()
  const parsed = new Date(value)
  return Number.isNaN(parsed.getTime()) ? null : parsed
}

function mapStatus(row) {
  const status = String(row.status || 'pending').toLowerCase()
  const response = String(row.quote_response || row.quoteResponse || '').toLowerCase()
  if (status === 'quote_sent' || status === 'quoted') return { status: 'quoted', quoteResponse: response || 'none' }
  if (status === 'accepted' || status === 'completed') return { status: 'completed', quoteResponse: 'accepted' }
  if (status === 'rejected') return { status: 'cancelled', quoteResponse: 'rejected' }
  if (status === 'cancelled' || status === 'canceled') {
    return { status: 'cancelled', quoteResponse: response === 'accepted' ? 'accepted' : 'rejected' }
  }
  return { status: 'pending', quoteResponse: response || 'none' }
}

function buildBooking(row) {
  const mapped = mapStatus(row)
  const eventDate = toDate(row.event_date) || toDate(row.eventDate)
  const timeText = row.event_time || row.eventTime || ''
  if (eventDate && timeText && !String(row.event_date || '').includes('T')) {
    const [hours, minutes] = String(timeText).split(':').map((part) => Number(part))
    if (Number.isFinite(hours) && Number.isFinite(minutes)) {
      eventDate.setHours(hours, minutes, 0, 0)
    }
  }

  const createdAt = toDate(row.created_at || row.createdAt) || new Date()
  const updatedAt = toDate(row.updated_at || row.updatedAt) || createdAt
  const location = row.location
  const locationMap =
    location && typeof location === 'object'
      ? {
          address: location.address || '',
          lat: Number.isFinite(Number(location.lat)) ? Number(location.lat) : null,
          lng: Number.isFinite(Number(location.lng)) ? Number(location.lng) : null,
        }
      : { address: String(location || ''), lat: null, lng: null }

  const budgetMin = row.budget_min ?? null
  const budgetMax = row.budget_max ?? null

  return {
    legacyId: row.id || null,
    legacySource: 'supabase',
    userId: row.user_id || row.userId || null,
    userEmail: String(row.email || row.user_email || row.customer_email || '').trim().toLowerCase(),
    userName: String(row.customer_name || row.user_name || row.name || '').trim(),
    userPhone: String(row.phone || row.user_phone || '').trim(),
    eventType: row.event_type || row.eventType || '',
    eventDate: eventDate ? admin.firestore.Timestamp.fromDate(eventDate) : null,
    eventTime: timeText,
    durationMinutes: row.duration_minutes ?? row.durationMinutes ?? null,
    numberOfPeople: row.guest_count ?? row.number_of_people ?? row.numberOfPeople ?? null,
    specialRequests: row.message || row.special_requests || row.specialRequests || '',
    estimatedPrice: row.estimated_price ?? row.estimatedPrice ?? null,
    currency: row.currency || 'GBP',
    location: locationMap,
    budgetMin,
    budgetMax,
    budget: budgetMax ?? budgetMin ?? null,
    referenceId: makeReferenceId(row),
    responseToken: generateResponseToken(),
    status: mapped.status,
    adminQuote: row.quoted_amount ?? row.quote_amount ?? null,
    depositOrFull: row.deposit_or_full ?? null,
    adminNotes: row.admin_notes || '',
    quoteResponse: mapped.quoteResponse,
    rejectionReason: row.rejection_reason || '',
    quotedAt: toDate(row.quote_sent_at || row.quoted_at)
      ? admin.firestore.Timestamp.fromDate(toDate(row.quote_sent_at || row.quoted_at))
      : null,
    customerRespondedAt: toDate(row.accepted_at || row.rejected_at)
      ? admin.firestore.Timestamp.fromDate(toDate(row.accepted_at || row.rejected_at))
      : null,
    source: 'supabase-migration',
    createdAt: admin.firestore.Timestamp.fromDate(createdAt),
    updatedAt: admin.firestore.Timestamp.fromDate(updatedAt),
  }
}

async function fetchPage(offset) {
  const url = new URL(`${SUPABASE_URL.replace(/\/$/, '')}/rest/v1/quote_requests`)
  url.searchParams.set('select', '*')
  url.searchParams.set('order', 'created_at.asc')
  url.searchParams.set('limit', String(PAGE_SIZE))
  url.searchParams.set('offset', String(offset))

  const response = await fetch(url, {
    headers: {
      apikey: SUPABASE_SERVICE_ROLE_KEY,
      Authorization: `Bearer ${SUPABASE_SERVICE_ROLE_KEY}`,
    },
  })

  if (!response.ok) {
    const body = await response.text().catch(() => '')
    throw new Error(`Supabase request failed (${response.status}): ${body.slice(0, 300)}`)
  }

  return response.json()
}

async function main() {
  console.log('\nWhippy Bois — Supabase to Firebase migration')
  console.log(`Mode: ${DRY_RUN ? 'DRY RUN (no writes)' : 'LIVE WRITE'}`)
  console.log(`Supabase: ${SUPABASE_URL}`)
  console.log('Firestore project: whippy-bois\n')

  let offset = 0
  let fetched = 0
  let created = 0
  let skipped = 0
  let historyRows = 0

  for (;;) {
    const rows = await fetchPage(offset)
    if (!Array.isArray(rows) || rows.length === 0) break
    fetched += rows.length

    let batch = db.batch()
    let batchCount = 0

    for (const row of rows) {
      if (!row.id) {
        skipped += 1
        continue
      }

      const docRef = db.collection('eventBookings').doc(String(row.id))
      const existing = await docRef.get()
      if (existing.exists) {
        skipped += 1
        continue
      }

      const booking = buildBooking(row)

      if (DRY_RUN) {
        if (created < 3) console.log('Sample booking:', JSON.stringify({ id: row.id, ...booking }, null, 2))
        created += 1
        continue
      }

      batch.set(docRef, booking)
      batch.set(db.collection('quote_status_history').doc(`migration_${row.id}`), {
        quoteId: docRef.id,
        referenceId: booking.referenceId,
        customerName: booking.userName,
        fromStatus: '',
        toStatus: booking.status,
        note: 'Imported from Supabase',
        actor: 'migration',
        createdAt: booking.createdAt,
      })
      batchCount += 2

      if (batchCount >= BATCH_LIMIT) {
        await batch.commit()
        batch = db.batch()
        batchCount = 0
      }

      created += 1
      historyRows += 1
    }

    if (!DRY_RUN && batchCount > 0) await batch.commit()

    if (rows.length < PAGE_SIZE) break
    offset += PAGE_SIZE
  }

  console.log('\nSummary')
  console.log(`  Rows fetched:      ${fetched}`)
  console.log(`  ${DRY_RUN ? 'To create' : 'Created'}:        ${created}`)
  console.log(`  Skipped existing:  ${skipped}`)
  console.log(`  History entries:   ${DRY_RUN ? created : historyRows}`)
  console.log(
    DRY_RUN
      ? '\nDry run complete. Re-run without --dry-run to import.\n'
      : '\nMigration complete. Verify a few records in the Firebase console before decommissioning Supabase.\n',
  )
}

main().catch((error) => {
  console.error('\nMigration failed:', error.message)
  process.exitCode = 1
})
