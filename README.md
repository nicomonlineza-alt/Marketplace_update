# Marketplace Update

A mobile-friendly listing workspace for SunSpa South Africa and Nicom-AI.

## Features
- Create, view, edit, duplicate and delete listing records.
- Separate SunSpa and Nicom-AI business profiles.
- Includes a starter Nicom-AI service listing for AI-powered social media marketing, content planning, publishing support and marketing workflow automation. It is saved as a draft with no invented price; confirm scope and pricing before publishing.
- Filter by business and status; search listing content.
- Store listing details, prices, descriptions, internal references, image previews and Facebook listing URLs.
- Track Draft, Ready to Publish, Published - manually confirmed, Needs Update and Archived states.
- Export and import JSON backups.
- Responsive dark neumorphism/glass-style interface.

## Run
Open `index.html` in a modern browser, or enable GitHub Pages for this repository (Settings → Pages → Deploy from a branch → main → /(root)).

## Data storage
This first version uses browser `localStorage`. Records stay in the browser and device where they were entered; they are not yet shared between devices or users. Use Export JSON regularly for backups. Image uploads are stored as browser data URLs and are limited to small images.

## Facebook Marketplace workflow
This app prepares and tracks listings. It does **not** publish, edit or delete live Facebook Marketplace listings. Those actions must be completed manually on Facebook:
- Create: https://www.facebook.com/marketplace/create/item
- Your listings: https://www.facebook.com/marketplace/you/selling

After manually publishing, paste the Facebook listing URL into the record and set its status to **Published - manually confirmed**. Deleting a record here only deletes the app's local record; it does not remove the Facebook listing.

No Facebook passwords, session cookies, private APIs, scraping or UI automation are used.

## Business defaults
- SunSpa South Africa: nationwide service area; https://sunspasouthafrica.com
- Nicom-AI: Cape Town only; https://nicom2.vercel.app

Use verified product/service information only. Do not invent stock availability, specifications, warranty terms or delivery promises.

## Marketplace AI dashboard
The app now includes a secure **Marketplace AI** dashboard alongside the existing listing workspace.

- Sign in with the Supabase Auth administrator account.
- The dashboard checks membership in the SunSpa organisation before loading business data.
- Reads active catalogue details through Supabase Row Level Security and does not request internal product cost prices.
- Calls the authenticated `marketplace-sales` Edge Function to generate AI replies.
- Stores customer messages, AI replies, conversations and optional contact details in Supabase.
- The OpenAI API key remains server-side in Supabase Edge Function secrets; it is not embedded in this website.
- AI replies are currently stored as queued and are **not sent** to Facebook, Messenger, Telegram, Gmail or customers. External channel integrations are not yet active.

The existing listing manager still stores listing drafts in browser localStorage. The AI dashboard uses the shared Supabase database.
