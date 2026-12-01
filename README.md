# YAMSmazing Cafes: Your All-in-one Map for Sips (Purple YAMS)

A Flask web app for finding cafés near NYU Washington Square and NYU Tandon. It runs on a shared MySQL 8.4 database hosted on Google Cloud SQL.

## What's in this folder
| Path | What it is |
|---|---|
| `app.py` | The whole Flask application (routes, SQL, security) |
| `templates/`, `public/static/` | HTML pages, CSS, and the JavaScript for the Explore page |
| `sql/01_schema_and_data.sql` | Milestone 3 dump: 12 tables, sample data, `CheckCafeRating`, `RemoveFromWantToTry` |
| `sql/02_migration.sql` | Milestone 4 additions: auto-increment IDs, unique/check constraints, 3 triggers, `CafeOverview` view, `DeleteCustomerAccount` procedure |
| `sql/03_security.sql` | Roles, users, GRANT/REVOKE (database-level security) |
| `hash_existing_passwords.py` | One-time script that hashes the plaintext sample passwords |
| `.env.example` | The settings the app reads |

## Where things are hosted
* **Database:** Google Cloud SQL for MySQL 8.4, database `yamsmazing_cafes`. One shared instance, so every user and every copy of the app reads and writes the same data.
* **App:** a Python 3.10+ Flask app. You can run it on any laptop with `python app.py` or gunicorn, or deploy it to Vercel (step 6). Every copy connects to the same Cloud SQL database.

## Deploy and run

### 1. Prerequisites
* Python 3.10 or newer, plus `pip`
* The `mysql` command-line client, or Cloud SQL Studio in the Google Cloud console
* Access to the Cloud SQL instance with an admin account (`root`)

### 2. Let your machine reach Cloud SQL
Pick one option:
* **Public IP:** in the Cloud console, open Cloud SQL → your instance → Connections → Networking → Authorized networks, and add your IP address. Then use the instance's public IP as `DB_HOST`.
* **Cloud SQL Auth Proxy:** run `./cloud-sql-proxy PROJECT:REGION:INSTANCE --port 3306` and use `DB_HOST=127.0.0.1`.

### 3. Build the database (once, as root)
```bash
mysql -h DB_HOST -u root -p < sql/01_schema_and_data.sql   # skip if the database already exists
mysql -h DB_HOST -u root -p < sql/02_migration.sql
# Edit sql/03_security.sql first: replace every CHANGE_ME password and rename yams_dev_member1-4
mysql -h DB_HOST -u root -p < sql/03_security.sql
```

### 4. Configure and install
```bash
python3 -m venv venv
source venv/bin/activate          # Windows: venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env              # then fill in DB_HOST, both passwords, SECRET_KEY, ADMIN_EMAILS
python hash_existing_passwords.py # one time: hashes the sample passwords in Login
```

### 5. Run
```bash
python app.py                     # http://localhost:5001
# or, for production-style multi-threaded serving:
gunicorn -w 2 --threads 4 -b 0.0.0.0:5001 app:app
```

**Sample accounts:** `student1@example.com` / `password123` … `student10@example.com` / `password012`.
Any email listed in `ADMIN_EMAILS` gets the admin view (for example, `student10@example.com`).

**Testing several users at once:** open the app in Chrome, Firefox and a private window, and log in as a different user in each. Each browser has its own session, and all of them share the one Cloud SQL database.

### 6. Deploy to Vercel
Vercel runs `app.py` as a serverless function and serves `public/` from its CDN. It reaches Cloud SQL through the Cloud SQL Python Connector, so no IP needs to be authorized.

1. In Google Cloud: IAM & Admin → Service Accounts → create one with the **Cloud SQL Client** role → Keys → Add key → JSON. Make sure the **Cloud SQL Admin API** is enabled.
2. In Vercel: Add New → Project → import the GitHub repo (framework preset: Flask).
3. Add these environment variables before deploying:

| Name | Value |
|---|---|
| `INSTANCE_CONNECTION_NAME` | `PROJECT:REGION:INSTANCE` (instance Overview page) |
| `GOOGLE_CREDENTIALS_JSON` | the entire contents of the JSON key file |
| `DB_NAME` | `yamsmazing_cafes` |
| `DB_USER`, `DB_PASSWORD` | `yams_web` and its password |
| `DB_ADMIN_USER`, `DB_ADMIN_PASSWORD` | `yams_web_admin` and its password |
| `SECRET_KEY` | a long random string |
| `ADMIN_EMAILS` | `student10@example.com` |
| `SESSION_COOKIE_SECURE` | `1` |
| `GOOGLE_PLACES_API_KEY` | Places API key, for café photos |

4. Deploy. Every push to `main` redeploys.

## Design
The UI follows the team's Figma designs (Login, Home, Explore, Saved, Profile).
* **Styles:** `public/static/style.css` (colors and fonts are variables at the top); icons in `public/static/icons.svg`; logo in `public/static/logo.png`.
* **Photos:** each café's photo comes from Google Places (set `GOOGLE_PLACES_API_KEY`), with the photographer credited on the photo as Google requires. To use your own photo instead, add `public/static/img/cafes/<CafeID>.jpg`. `hero.jpg` is the Home page photo.
* **Explore map:** Leaflet with Esri's light-gray basemap. Pin positions are in `CAFE_COORDS` in `app.py`; add an entry when you add a café.

## Features
| Requirement | Where it is in the app |
|---|---|
| Retrieve | Home ("Popular near you"), Explore, café details (menu and reviews), Saved, Profile, People |
| Add | Sign up, Want to try, Mark visited (with a review), Favorite, Follow |
| Update | Edit review, change display name, change password; admins also edit café details and menu prices |
| Delete | Remove from want-to-try, visited or favorites; delete review; unfollow; delete account |
| Search / filter / sort / export | Explore: search by café, drink or food, filter by campus, Wi-Fi, outlets, vegan food, rating and price, sort 5 ways, export CSV. Saved: search, sort, export CSV or JSON |
| Dynamic UI | Explore results update on every filter change with no page reload (`fetch` to `/api/cafes`); tab counts and buttons change as you save cafés |
| Multiple users | Each request gets its own DB connection and transaction; sessions are per browser |
| Returning users | Log in to see your existing saved cafés, reviews and follows |
