# Whippy Bois — Play Store Deployment Notes

**Version:** `1.0.6`  
**Build / versionCode:** `6`  
**Previous:** `1.0.5+5`  
**Package:** `com.whippy_bois.app`  
**Date:** 28 Sep 2026  

---

## Play Store “What’s new” (short — paste into Console)

```
Bug fixes and improvements for a smoother experience:
• Fixed admin screens overflow and layout on mobile
• Fixed driver back navigation and notification badges
• Event booking form now clears after a successful booking
• Improved notification history and customer detail modal
• App content no longer sits under the system navigation bar
• Profile photo upload temporarily disabled
```

---

## Full change log (internal)

### Admin app — mobile layout & UX
- Fixed overflow / clipping on Customers, Customer Requests, Event Bookings, and Streets screens
- Export / badge / filter rows stack correctly on narrow screens
- Streets / Menu / Routes tabs use equal full-width layout (no cramped chips)
- Routes tab: driver list full-width on phone; detail opens full-screen with back
- Driver detail header: Last seen and Sent / Responses / Remaining no longer overlap
- Notification History: card layout on mobile so Status / Sent time don’t mix
- Customer Details modal: scrollable body, sticky Close + Save Notes, respects system nav bar
- Admin shell pads content above Android back / home / recent bar
- Add / Edit Driver errors show inside the dialog (not behind the modal)

### Driver app
- Back from Route / Alerts / Profile returns to Dashboard (no blank black screen)
- System back goes to Dashboard instead of exiting to empty stack
- Alerts bottom-nav badge uses live **unread** count only (removed hardcoded “3”)
- Dashboard bell opens Alerts tab
- Decorative profile camera control commented out

### Customer app
- Event booking form resets after successful submit (event type, date, time, location, guests, notes, terms)
- Profile photo pick / upload temporarily disabled (camera button hidden)

### Build / store
- Version bumped: **1.0.4+3 → 1.0.4+4**
- Application ID set to Play Store package: **com.whippy_bois.app**

---

## Build commands

```bash
flutter clean
flutter pub get
flutter build appbundle --release
```

Output AAB:  
`build/app/outputs/bundle/release/app-release.aab`

APK (optional testing):  
```bash
flutter build apk --release
```

---

## Play Console checklist

1. Upload `app-release.aab` to production or internal testing track  
2. Set version name `1.0.4` / version code `3` (from AAB)  
3. Paste short “What’s new” text above  
4. Confirm signing key matches previous release  
5. Smoke-test on a physical device:
   - Admin: history cards, customer modal Save/Close, no content under nav bar  
   - Driver: back navigation, unread badge only  
   - Customer: book event → form clears; no profile photo upload  
6. Submit for review  

---

## Notes for reviewers / QA

- Profile image upload is intentionally off; initials / existing images still display where stored  
- Driver and customer use bottom navigation; admin uses drawer on phone  
- Notification history uses cards on phones and a scrollable table on wider layouts  
