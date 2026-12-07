# AquaCare AI Automation (n8n + Groq + Hugging Face + ImgBB + Meta Graph API + WAHA)

Zero-cost daily social media automation that picks 1 unposted AquaCare product per day from Google Sheets, generates an AI studio image + AI caption with hashtags, posts to Instagram automatically, and publishes to WhatsApp Status via WAHA.

## Free Stack Used (₹0)
- **Orchestrator**: n8n (Self-hosted via Docker)
- **Catalog Queue**: Google Sheets (`products_sheet_template.csv` imported as sheet `Products`)
- **AI Caption + Hashtags**: Groq Free Tier (`llama-3.3-70b-versatile`) — or Gemini API Free Tier
- **AI Product Image**: Hugging Face Inference API (`black-forest-labs/FLUX.1-schnell`)
- **Public Image Hosting**: ImgBB Free API (or Cloudinary unsigned upload preset)
- **Instagram Publishing**: Meta Graph API (`v21.0` `/media` + `/media_publish`)
- **Bonus (+10 pts) WhatsApp Status**: WAHA (`devlikeapro/waha` Docker container) using a secondary WhatsApp number

## Quick Setup
1. Copy `.env.example` to `.env` and fill in your free keys:
   - `GROQ_API_KEY` from https://console.groq.com/keys
   - `HF_TOKEN` from https://huggingface.co/settings/tokens
   - `IMGBB_API_KEY` from https://api.imgbb.com/
   - `META_IG_USER_ID` & `META_ACCESS_TOKEN` from Meta Developer Portal (Instagram Graph API)
   - `GOOGLE_SHEET_ID` after importing `products_sheet_template.csv` into Google Sheets (tab name: `Products`)
2. Start Docker containers:
   ```powershell
   cd automation
   docker compose up -d
   ```
3. Open **n8n** at `http://localhost:5678`, connect your Google Sheets OAuth2 credential, and import `n8n/aquacare-daily-social-workflow.json`.
4. Toggle the workflow **Active** so the **Daily 9 AM Schedule Trigger** runs automatically without manual input.
5. (Bonus WhatsApp Status): Open WAHA dashboard at `http://localhost:3000/dashboard`, start the `default` session, and scan the QR code using a **secondary** WhatsApp number.
