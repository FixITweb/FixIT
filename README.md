

# FixIT – Smart Local Service Marketplace

<p align="center">
	<img src="frontend/assets/splash-screen.png" alt="FixIT Splash Screen" width="250" />
</p>

![Status](https://img.shields.io/badge/status-In%20Development-blue)
**Last Updated:** December 2026

---

## 🚀 Overview

FixIT is a smart, full-stack local service marketplace platform that connects customers with local service providers. It includes a DIY AI repair guide, a complete booking lifecycle, smart search, and role-based dashboards for both customers and workers.

- **Web App (`web/`):** React + TypeScript site for customers and technicians, works on phones and desktops
- **Flutter App (`frontend/`):** Mobile app (Android/iOS) with the same design as the web app
- **Django Backend (`backend/`):** One secure REST API with JWT authentication that both apps use, with an AI guide powered by OpenRouter

---

## 🎯 Key Features

### Customer Side
- **Authentication:** JWT-based register/login, role-based navigation
- **Service Marketplace:** Browse, search, filter, and book services
- **AI Guide:** Ask an AI assistant for step-by-step DIY fix instructions (powered by OpenRouter)
- **Smart Job Requests:** Post requests for services not yet listed
- **Booking System:** Full booking lifecycle with a status timeline, an optional note and preferred time, and cancellation
- **Rating System:** Rate and review workers after a completed job
- **Real-Time Notifications:** Service and booking alerts
- **Profile Management:** View and edit name, email and phone
- **Google Maps Integration:** Visual location pins on service cards

### Worker Side
- **Worker Dashboard:** Stats overview (earnings, bookings, ratings)
- **My Services:** Create and manage offered services
- **Job Management:** Accept, decline and complete jobs; call the customer or get directions once accepted
- **Notifications:** Job request and booking alerts
- **Worker Profile & Ratings:** Public-facing profile with reviews

### General
- **Enhanced Search:** Fuzzy search with suggestions (RapidFuzz)
- **One Design System:** The web and Flutter apps share colours, fonts (DM Sans and Space Grotesk), cards and status colours
- **Theme System:** Light/dark mode toggle
- **Responsive Design:** Adapts to all screen sizes
- **Production Hardening:** Input validation, rate limiting on login/sign-up/AI guide, HTTPS-only settings, a health check endpoint

---

## 🏗️ Architecture

```
FixIT/
├── backend/                  # Django REST API
│   ├── manage.py
│   ├── requirements.txt
│   ├── .env.example          # Copy to .env and fill in secrets
│   ├── config/               # Django settings & root URL config
│   │   ├── settings.py
│   │   └── urls.py
│   └── fixitapp/             # Main Django app
│       ├── models.py
│       ├── views.py
│       ├── serializers.py
│       └── urls.py
├── frontend/                 # Flutter app
│   ├── lib/
│   │   ├── core/             # Router, network client, theme (design tokens)
│   │   ├── features/         # Feature modules (auth, bookings, search, etc.)
│   │   └── shared/widgets/   # Shared UI (fixit_ui.dart mirrors the web components)
│   └── pubspec.yaml
└── web/                      # React web app
    ├── src/
    │   ├── lib/              # API client, auth, data hooks, formatting
    │   ├── components/       # UI primitives, map, app shell
    │   └── pages/            # Customer, technician and shared pages
    ├── index.html
    └── package.json
```

**Web stack:** React 19, TypeScript, Vite, Tailwind CSS v4, TanStack Query, React Router, Motion, Leaflet (OpenStreetMap), Vitest.

---

## ⚙️ Environment Setup

### Backend — `.env` file

Copy `.env.example` to `.env` and fill in your values:

```bash
cp .env.example .env   # Linux/macOS
copy .env.example .env  # Windows
```

Required variables:

```env
SECRET_KEY=your-django-secret-key
DEBUG=True
ALLOWED_HOSTS=localhost,127.0.0.1,10.0.2.2   # 10.0.2.2 = your PC as seen from the Android emulator

DB_NAME=your_db_name
DB_USER=your_db_user
DB_PASSWORD=your_db_password
DB_HOST=your_db_host
DB_PORT=5432
DB_SSLMODE=require                            # use "disable" for a local Postgres without SSL

OPENROUTER_API_KEY=your_openrouter_api_key   # Get one free at openrouter.ai
```

Optional variables:

| Variable | Default | What it does |
|----------|---------|--------------|
| `DATABASE_URL` | — | One Postgres URL instead of the `DB_*` values (Render sets this) |
| `CORS_ALLOWED_ORIGINS` | any site | Comma-separated sites allowed to call the API from a browser, e.g. `https://fixit-web.onrender.com`. **Set this in production.** |
| `CSRF_TRUSTED_ORIGINS` | — | Comma-separated trusted origins for the Django admin |
| `OPENROUTER_MODEL` | `openai/gpt-4o-mini` | AI model used by the guide |
| `LOGIN_THROTTLE_RATE` | `10/min` | Login attempts allowed per IP address |
| `REGISTER_THROTTLE_RATE` | `20/hour` | Sign-ups allowed per IP address |
| `AI_GUIDE_THROTTLE_RATE` | `20/hour` | AI guide requests allowed per user |
| `SECURE_SSL_REDIRECT` | `True` | Redirect HTTP to HTTPS when `DEBUG=False` |
| `SECURE_HSTS_SECONDS` | `2592000` (30 days) | How long browsers must use HTTPS only |
| `LOG_LEVEL` / `DJANGO_LOG_LEVEL` | `INFO` / `WARNING` | Log detail |

### Web app — `web/.env`

```env
VITE_API_BASE_URL=http://127.0.0.1:8000/api/   # the backend's /api/ address
VITE_CURRENCY_SYMBOL=$                         # shown before prices
```

- **No database set and `DEBUG=True`:** the backend uses a local SQLite file (`backend/db.sqlite3`), so you can run it with only `SECRET_KEY` and `DEBUG=True`.
- **No database set and `DEBUG=False`:** startup stops with an error instead of silently using SQLite.
- `ALLOWED_HOSTS` defaults to the Render host plus `localhost`, `127.0.0.1` and `10.0.2.2`.

> **Render deployment:** Set all these as Environment Variables in your Render service dashboard instead of a `.env` file.

---

## 🚀 Quick Start

### 1. Backend (Django)

```bash
cd backend
python -m venv .venv
.venv\Scripts\activate        # Windows
# source .venv/bin/activate   # macOS/Linux
pip install -r requirements.txt
cp .env.example .env          # then fill in your values
python manage.py migrate
python manage.py seed_demo     # optional: demo technicians, a customer and 10 services
python manage.py runserver
```

`seed_demo` only runs with `DEBUG=True`. It creates the customer `Hana` and the technicians `Abebe_Plumbing`, `Selam_Electric`, `Dawit_Appliances`, `Meron_Mobile` and `Yonas_Woodwork`. They share the password set as `DEMO_PASSWORD` in `backend/fixitapp/management/commands/seed_demo.py`.

### 2. Web app (React)

```bash
cd web
npm install
cp .env.example .env          # point VITE_API_BASE_URL at your backend
npm run dev                   # http://127.0.0.1:5173
```

Production build: `npm run build` (output in `web/dist/`).

### 3. Mobile app (Flutter)

```bash
cd frontend
flutter pub get
flutter run
```

The app talks to the deployed backend by default. To use your local backend instead:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/     # Android emulator
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/    # web / desktop
```

---

## 🌐 API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `health/` | Health check (also checks the database); no login needed |
| POST | `auth/register/` | Register a new user (returns 201); rate-limited |
| POST | `auth/login/` | Login: returns JWT tokens and the user's profile; rate-limited |
| POST | `auth/refresh/` | Exchange a refresh token for new tokens |
| GET/PUT/PATCH | `auth/profile/` | Get or update profile (name, email, phone, location) |
| GET/POST | `services/` | List (with filters, distance and rating) or create services |
| GET/PUT/PATCH/DELETE | `services/<id>/` | Get, update, or delete a service |
| GET | `my-services/` | Worker's own services |
| GET | `workers/<id>/` | A technician's public profile: rating, jobs done, services |
| GET | `search/` | Smart fuzzy search |
| GET/POST | `requests/` | List or create job requests (customers only) |
| DELETE | `requests/<id>/` | Delete your own job request |
| GET/POST | `bookings/` | List or create bookings (optional `note` and `scheduled_for`); one active booking per service |
| PUT/PATCH | `bookings/<id>/` | Worker updates booking status (`pending → accepted/rejected`, `accepted → completed/rejected`) |
| DELETE | `booking/delete/<id>/` | Customer cancels a pending or rejected booking |
| POST | `ratings/` | Submit a worker rating |
| GET | `ratings/<worker_id>/` | Get ratings for a worker (public) |
| GET | `categories/` | List service categories (public) |
| GET | `notifications/` | List notifications |
| PUT | `notifications/<id>/` | Mark notification as read |
| PUT/POST | `notifications/read-all/` | Mark all notifications as read |
| GET | `worker/dashboard/` | Worker stats, including bookings by status |
| POST | `ai-guide/` | AI-generated DIY fix steps (login required, max 1000 characters, rate-limited) |

---

## 🧪 Testing

```bash
# Backend (46 tests)
cd backend && python manage.py test fixitapp

# Web app (unit tests, type check, build)
cd web && npm test && npm run typecheck && npm run build

# Flutter (33 tests)
cd frontend && flutter test

# Production settings check
cd backend && python manage.py check --deploy
```

---

## 🏆 Status

| Area | Completion | Notes |
|------|-----------|-------|
| Web app | ✅ | All customer and technician flows |
| Flutter app | ✅ | Redesigned to match the web app |
| Backend | ✅ | Validated inputs, rate limits, health check |
| Integration | 100% | Both apps use the same API; no mock data |
| AI Guide | ✅ | Powered by OpenRouter (gpt-4o-mini by default) |
| Maps | ✅ | OpenStreetMap on the web, maps in the Flutter app |

---

## ❓ FAQ

**Q: How do I report a bug or request a feature?**
A: Please open an issue or pull request in the repository.

**Q: What AI model powers the AI Guide?**
A: `openai/gpt-4o-mini` via OpenRouter by default. Set `OPENROUTER_MODEL` to use another model.

**Q: What platforms are supported?**
A: Any browser through the web app, plus Android and iOS through the Flutter app.

**Q: How is it deployed?**
A: `render.yaml` defines two Render services: the Django API (`fixit-backend`, health-checked at `/api/health/`) and the web app as a static site (`fixit-web`). After the first deploy, set `CORS_ALLOWED_ORIGINS` on the backend to the web app's address.

**Q: How do I reset the backend database?**
A: Run `python manage.py flush` in the backend directory (deletes all data).

---

## 🙏 Credits

- **Web:** React / TypeScript / Vite / Tailwind CSS
- **Mobile:** Flutter / Dart
- **Backend:** Django / Python / Django REST Framework
- **AI:** OpenRouter API
- **Search:** RapidFuzz

