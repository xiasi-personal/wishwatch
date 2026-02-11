# WishWatch

**Stop overpaying. Stop endless browsing. Let AI find your deals.**

WishWatch is a native iOS app that lets users build a wish list and automatically
surfaces the best discounted matches from major retailers using an ML-powered
backend. Users save money without lifting a finger after the initial wish entry.

---

## Architecture

```
WishWatch/
├── ios/                    ← SwiftUI native iOS app (App Store ready)
│   └── WishWatch/
│       ├── App/            ← Entry point
│       ├── Models/         ← Codable data models
│       ├── ViewModels/     ← @Observable view model
│       ├── Views/          ← Dashboard, WishList, Deals, AddWish
│       │   └── Components/ ← Reusable cards, rings, pills
│       ├── Services/       ← Async API client
│       ├── Theme/          ← Colour palette & modifiers
│       └── Assets.xcassets
│
├── backend/                ← Python FastAPI + ML engine
│   ├── main.py             ← API routes
│   ├── models.py           ← Pydantic schemas
│   ├── ml/
│   │   └── deal_matcher.py ← TF-IDF + cosine similarity matcher
│   ├── data/
│   │   └── mock_catalog.json
│   ├── requirements.txt
│   └── venv/
│
└── README.md
```

## Quick start

### 1. Start the Python backend

```bash
cd backend
python3 -m venv venv          # (skip if venv already exists)
source venv/bin/activate
pip install -r requirements.txt
uvicorn main:app --reload --port 4000
```

The API runs at **http://localhost:4000**. Verify with:

```bash
curl http://localhost:4000/health
```

### 2. Open the iOS app in Xcode

1. Open **Xcode → File → New → Project → iOS → App**.
2. Fill in the project options:
   - **Product Name**: `WishWatch`
   - **Organization Identifier**: `com.wishwatch`
   - **Interface**: **SwiftUI**
   - **Language**: **Swift**
   - **Testing System**: **None**
   - **Storage**: **None**
3. Delete the auto-generated `ContentView.swift`.
4. Drag the contents of `ios/WishWatch/` into the Xcode project navigator
   (check "Copy items if needed" and add to the WishWatch target).
5. In the project settings set:
   - **iOS Deployment Target**: 16.0+
   - **Info.plist File**: `WishWatch/Info.plist`
6. Build & run on the Simulator or a device.

> **Device testing:** change `baseURL` in `Services/APIService.swift` to your
> Mac's LAN IP (e.g. `http://192.168.1.42:4000`).

---

## Features

| Feature | Description |
|---|---|
| **Dashboard** | Savings ring, stats grid, top deals preview |
| **Wish List** | Add / delete wishes with category, budget, deadline |
| **Live Deals** | ML-ranked deals with discount %, retailer, confidence score |
| **ML Matching** | TF-IDF vectorisation + cosine similarity + category/price boosting |
| **Savings Tracker** | Running total of money saved from purchased deals |

## ML Engine details

The deal matcher in `backend/ml/deal_matcher.py` works as follows:

1. **TF-IDF Vectorisation** — both wish text and product catalog text are
   vectorised with scikit-learn's `TfidfVectorizer` using unigrams + bigrams.
2. **Cosine Similarity** — each wish is scored against every catalog item.
3. **Category Boost** — +20% when categories match exactly.
4. **Discount Bonus** — higher discount % adds up to +15% to the score.
5. **Price Filter** — items above the user's budget ceiling are excluded.

This approach is lightweight, fast, and accurate. Replace the mock catalog with
real retailer API integrations to go to production.

## API Endpoints

| Method | Path | Description |
|---|---|---|
| GET | `/health` | Health check |
| GET | `/wishes` | List all wishes |
| POST | `/wishes` | Create a wish |
| DELETE | `/wishes/:id` | Delete a wish |
| POST | `/wishes/:id/purchased` | Mark wish as purchased |
| GET | `/deals` | List all matched deals |
| GET | `/deals/:wish_id` | Deals for a specific wish |
| POST | `/deals/refresh` | Re-run ML matcher |
| GET | `/savings` | Savings summary |

## Tech stack

- **iOS**: Swift 5.9, SwiftUI, async/await, MVVM
- **Backend**: Python 3.9+, FastAPI, Pydantic v2
- **ML**: scikit-learn (TF-IDF + cosine similarity), NumPy

## Next steps for production

- [ ] Replace mock catalog with real retailer APIs (Amazon, Target, Best Buy, Walmart)
- [ ] Add persistent database (PostgreSQL / SQLite)
- [ ] User auth (Sign in with Apple)
- [ ] Push notifications when deals are found
- [ ] Background deal scanning with APScheduler / Celery
- [ ] App Store assets (icon, screenshots, description)
