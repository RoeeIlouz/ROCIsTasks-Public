---
type: plan
status: active
tags: [microsoft-store, pwa, pwabuilder, rocis-tasks, distribution]
relatedTo: [1.0.1+124-checklist.md]
---

# ROCIs Tasks in the Microsoft Store (as a PWA)

The Tasks web app (https://tasks.rocisapps.com) can be listed in the Microsoft Store as an installable Windows app without new code: PWABuilder wraps the live site in a Store package. Updates to the web app reach Store users automatically; the package only needs resubmitting when the manifest's name or icons change.

## Ready in the repo

- `web/manifest.json`: id, name, icons (192/512, maskable), shortcuts, a description written for everyone, and three phone screenshots (`web/screenshots/`).
- `web/rocis_sw.js` + `web/flutter_bootstrap.js`: an offline-capable service worker. PWABuilder's report scores the app on this.

Deploy the web build first (`flutter build web --release`, then the usual Firebase Hosting deploy), so the live site serves the new manifest and worker.

## Owner steps (accounts and submissions)

1. **Partner Center account.** Register as an individual developer at the Microsoft Store developer sign-up (partner.microsoft.com). Check the current fee on the sign-up page before paying.
2. **Reserve the name** "ROCIs Tasks" under Apps and games, New product, MSIX or PWA app. Copy the Package ID, Publisher ID and Publisher display name from Product identity.
3. **Package.** On pwabuilder.com enter `https://tasks.rocisapps.com`, review the report, choose Package for stores, Windows, and paste the three values from step 2. Download the zip; it holds the `.msixbundle` to upload and a test package.
4. **Submission.** Upload the `.msixbundle`; for the listing, reuse the English Play text from `docs/marketing/store_listings_metadata.json` (all 8 languages are there). Screenshots: Windows listings want desktop-size images (at least 1366x768); take them from the web app in a desktop browser window, since the phone screenshots in `web/screenshots/` are narrow.
5. **Age rating** questionnaire (no user-generated public content; sharing is by private link) and **privacy policy** URL: https://rocisapps.com/privacy.html.

## Notes

- Test Google sign-in and Google Tasks sync in the test package before submitting; the web app signs in through a browser popup.
- The package is a thin wrapper, so the Store's review checks the live site: keep tasks.rocisapps.com up and fast during review.
