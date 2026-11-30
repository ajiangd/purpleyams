"""YAMSmazing Cafes - Your All-in-one Map for Sips (Purple YAMS, Milestone 4).

Flask web app on the shared `yamsmazing_cafes` MySQL database (Google Cloud SQL).
Each HTTP request opens its own database connection and transaction, so many
users in different browsers can use the app at the same time.
"""
import csv
import io
import os
import re
import secrets
from datetime import date, datetime
from functools import wraps

import pymysql
from flask import (Flask, Response, abort, flash, g, jsonify, redirect,
                   render_template, request, session, url_for)
from werkzeug.security import check_password_hash, generate_password_hash
from zoneinfo import ZoneInfo

try:  # optional: load settings from a .env file
    from dotenv import load_dotenv
    load_dotenv()
except ImportError:
    pass

app = Flask(__name__)
app.config.update(
    SECRET_KEY=os.environ.get("SECRET_KEY") or secrets.token_hex(32),
    SESSION_COOKIE_HTTPONLY=True,       # JavaScript can't read the session cookie
    SESSION_COOKIE_SAMESITE="Lax",      # cookie isn't sent on cross-site POSTs
    SESSION_COOKIE_SECURE=os.environ.get("SESSION_COOKIE_SECURE") == "1",  # set to 1 behind HTTPS
    PERMANENT_SESSION_LIFETIME=60 * 60 * 8,
)

ADMIN_EMAILS = {e.strip().lower() for e in os.environ.get("ADMIN_EMAILS", "").split(",") if e.strip()}
EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
MIN_PASSWORD_LEN = 8
NYC = ZoneInfo("America/New_York")


# ---------------------------------------------------------------- database
def _connect(admin=False):
    """Open a connection as the least-privileged MySQL account for this user.

    Customers use DB_USER (role yams_app_customer). Signed-in admins use
    DB_ADMIN_USER (role yams_app_admin), which may also edit cafe details.
    """
    user = os.environ.get("DB_ADMIN_USER") if admin else os.environ.get("DB_USER")
    password = os.environ.get("DB_ADMIN_PASSWORD") if admin else os.environ.get("DB_PASSWORD")
    kwargs = dict(
        user=user or "yams_web",
        password=password or "",
        database=os.environ.get("DB_NAME", "yamsmazing_cafes"),
        cursorclass=pymysql.cursors.DictCursor,
        autocommit=False,
        charset="utf8mb4",
    )
    if os.environ.get("DB_SOCKET"):            # Cloud Run + Cloud SQL unix socket
        kwargs["unix_socket"] = os.environ["DB_SOCKET"]
    else:                                      # public IP or Cloud SQL Auth Proxy
        kwargs["host"] = os.environ.get("DB_HOST", "127.0.0.1")
        kwargs["port"] = int(os.environ.get("DB_PORT", "3306"))
    return pymysql.connect(**kwargs)


def db(admin=False):
    key = "db_admin" if admin else "db"
    if key not in g:
        g.setdefault(key, _connect(admin))
    return g.get(key)


@app.teardown_appcontext
def close_db(exc):
    for key in ("db", "db_admin"):
        conn = g.pop(key, None)
        if conn is not None:
            try:
                if exc is None:
                    conn.commit()
                else:
                    conn.rollback()
            finally:
                conn.close()


def query(sql, args=(), one=False, admin=False):
    """Run a parameterized query. Values are never pasted into SQL text."""
    with db(admin).cursor() as cur:
        cur.execute(sql, args)
        rows = cur.fetchall()
    return (rows[0] if rows else None) if one else rows


def execute(sql, args=(), admin=False):
    with db(admin).cursor() as cur:
        cur.execute(sql, args)
        return cur.lastrowid


def db_error_message(err):
    """Turn trigger / constraint errors into something a user can read."""
    code = err.args[0] if err.args else None
    msg = err.args[1] if len(err.args) > 1 else str(err)
    if code == 1644:            # SIGNAL from one of our triggers
        return msg
    if code == 3819:            # CHECK constraint
        if "CheckCafeRating" in msg:
            return "Rating must be between 0 and 5."
        if "CheckNoSelfFollow" in msg:
            return "You can't follow yourself."
    if code == 1062:            # duplicate key
        return "That's already saved."
    if code == 1142 or code == 1143:   # privilege denied by MySQL
        return "You don't have permission to do that."
    return "Something went wrong. Please try again."


# ---------------------------------------------------------------- security helpers
def current_user():
    if "customer_id" not in session:
        return None
    return {"id": session["customer_id"], "name": session.get("name"),
            "is_admin": session.get("is_admin", False)}


def login_required(view):
    @wraps(view)
    def wrapped(*args, **kwargs):
        if "customer_id" not in session:
            flash("Please log in first.", "info")
            return redirect(url_for("login", next=request.path))
        return view(*args, **kwargs)
    return wrapped


def admin_required(view):
    @wraps(view)
    def wrapped(*args, **kwargs):
        if "customer_id" not in session:
            return redirect(url_for("login", next=request.path))
        if not session.get("is_admin"):
            abort(403)
        return view(*args, **kwargs)
    return wrapped


def csrf_token():
    if "_csrf" not in session:
        session["_csrf"] = secrets.token_urlsafe(32)
    return session["_csrf"]


@app.before_request
def check_csrf():
    """Every form POST must carry the token that was put in the page we served."""
    if request.method == "POST":
        sent = request.form.get("_csrf") or request.headers.get("X-CSRF-Token")
        if not sent or not secrets.compare_digest(sent, session.get("_csrf", "")):
            abort(400, "Invalid or missing form token. Reload the page and try again.")


def safe_next(target):
    """Only redirect to paths on this site (prevents open redirects)."""
    if target and target.startswith("/") and not target.startswith("//"):
        return target
    return url_for("explore")


@app.context_processor
def inject_globals():
    return {"me": current_user(), "csrf_token": csrf_token, "cafe_photo": cafe_photo,
            "hours_status": hours_status, "initials": initials,
            "campuses": query("SELECT CampusID, Name FROM Campus ORDER BY CampusID")}


# ---------------------------------------------------------------- display helpers
# Map pins for the Explore page (looked up from each cafe's address on OpenStreetMap).
CAFE_COORDS = {
    1: (40.72979, -73.99787), 2: (40.72961, -73.99635), 3: (40.72968, -73.99880),
    4: (40.73063, -73.99514), 5: (40.73280, -73.99797), 6: (40.72998, -73.99959),
    7: (40.72833, -73.99522), 8: (40.73264, -73.99402), 9: (40.73047, -73.99459),
    10: (40.72912, -73.99835), 11: (40.69335, -73.98572), 12: (40.69410, -73.98679),
    13: (40.69318, -73.98545), 14: (40.69192, -73.99147), 15: (40.68860, -73.98347),
    16: (40.69268, -73.98710), 17: (40.68963, -73.98820),
}
PHOTO_DIR = os.path.join(app.static_folder, "img", "cafes")


def cafe_photo(cafe_id):
    """URL of static/img/cafes/<id>.jpg (or .png/.webp) if someone added one, else None."""
    for ext in ("jpg", "jpeg", "png", "webp"):
        if os.path.exists(os.path.join(PHOTO_DIR, f"{cafe_id}.{ext}")):
            return url_for("static", filename=f"img/cafes/{cafe_id}.{ext}")
    return None


def _parse_time(text):
    m = re.fullmatch(r"\s*(\d{1,2})(?::(\d{2}))?\s*([AaPp])\.?[Mm]\.?\s*", text or "")
    if not m:
        return None
    h = int(m[1]) % 12 + (12 if m[3].lower() == "p" else 0)
    return h * 60 + int(m[2] or 0)


def _short_time(text):
    return re.sub(r":00\b", "", text.strip())   # "8:00 PM" -> "8 PM"


def hours_status(hours):
    """{'open': True/False/None, 'note': 'Closes at 8 PM'} from text like '7:00 AM - 8:00 PM'."""
    parts = re.split(r"\s*[-–]\s*", hours or "")
    if len(parts) != 2:
        return {"open": None, "note": hours or ""}
    start, end = _parse_time(parts[0]), _parse_time(parts[1])
    if start is None or end is None:
        return {"open": None, "note": hours}
    now = datetime.now(NYC)
    minutes = now.hour * 60 + now.minute
    is_open = start <= minutes < end if start < end else (minutes >= start or minutes < end)
    note = f"Closes at {_short_time(parts[1])}" if is_open else f"Opens at {_short_time(parts[0])}"
    return {"open": is_open, "note": note}


@app.template_filter("short_campus")
def short_campus(name):
    """'NYU Tandon School of Engineering' -> 'Tandon', 'NYU Washington Square Campus' -> 'Washington Square'."""
    return re.sub(r"^NYU\s+|\s+(Campus|School of Engineering)$", "", name or "")


def initials(name):
    words = (name or "?").split()
    return "".join(w[0] for w in words[:2]).upper()


def decorate(rows):
    """Add map position, photo and open/closed status to CafeOverview rows."""
    for r in rows:
        r["Lat"], r["Lng"] = CAFE_COORDS.get(r["CafeID"], (None, None))
        r["Photo"] = cafe_photo(r["CafeID"])
        st = hours_status(r.get("OperatingHrs"))
        r["OpenNow"], r["HoursNote"] = st["open"], st["note"]
    return rows


@app.after_request
def security_headers(resp):
    resp.headers.setdefault("X-Content-Type-Options", "nosniff")
    resp.headers.setdefault("X-Frame-Options", "DENY")
    resp.headers.setdefault("Referrer-Policy", "same-origin")
    return resp


# ---------------------------------------------------------------- auth
@app.route("/signup", methods=["GET", "POST"])
def signup():
    if request.method == "POST":
        name = request.form.get("name", "").strip()
        email = request.form.get("email", "").strip().lower()
        password = request.form.get("password", "")
        confirm = request.form.get("confirm", "")
        errors = []
        if not name or len(name) > 100:
            errors.append("Enter your name (up to 100 characters).")
        if not EMAIL_RE.match(email) or len(email) > 255:
            errors.append("Enter a valid email address.")
        if len(password) < MIN_PASSWORD_LEN:
            errors.append(f"Password must be at least {MIN_PASSWORD_LEN} characters.")
        if password != confirm:
            errors.append("Passwords don't match.")
        if not errors and query("SELECT 1 FROM Login WHERE Email=%s", (email,), one=True):
            errors.append("An account with that email already exists.")
        if errors:
            for e in errors:
                flash(e, "error")
            return render_template("signup.html", name=name, email=email)
        try:
            # Customer + Login are created in ONE transaction: both or neither.
            cid = execute("INSERT INTO Customer (Name) VALUES (%s)", (name,))
            execute("INSERT INTO Login (CustomerID, Email, Password) VALUES (%s, %s, %s)",
                    (cid, email, generate_password_hash(password)))
            db().commit()
        except pymysql.err.IntegrityError:
            db().rollback()   # another user grabbed this email a moment ago
            flash("An account with that email already exists.", "error")
            return render_template("signup.html", name=name, email=email)
        _start_session(cid, name, email)
        flash(f"Welcome to YAMS, {name}!", "success")
        return redirect(url_for("explore"))
    return render_template("signup.html")


@app.route("/login", methods=["GET", "POST"])
def login():
    if request.method == "POST":
        email = request.form.get("email", "").strip().lower()
        password = request.form.get("password", "")
        row = query("""SELECT l.CustomerID, l.Password, c.Name
                         FROM Login l JOIN Customer c ON c.CustomerID = l.CustomerID
                        WHERE l.Email = %s""", (email,), one=True)
        if row and check_password_hash(row["Password"], password):
            _start_session(row["CustomerID"], row["Name"], email)
            flash(f"Welcome back, {row['Name']}!", "success")
            return redirect(safe_next(request.args.get("next")))
        # Same message whether the email or the password was wrong.
        flash("Incorrect email or password.", "error")
        return render_template("login.html", email=email)
    return render_template("login.html")


def _start_session(customer_id, name, email):
    session.clear()                         # drop any pre-login session data
    session.permanent = True
    session["customer_id"] = customer_id
    session["name"] = name
    session["is_admin"] = email.lower() in ADMIN_EMAILS
    csrf_token()


@app.route("/logout", methods=["POST"])
def logout():
    session.clear()
    flash("You're logged out.", "info")
    return redirect(url_for("home"))


# ---------------------------------------------------------------- browse
SORTS = {
    "rating": "Rating IS NULL, Rating DESC, Name",
    "name": "Name",
    "price": "MinDrinkPrice IS NULL, MinDrinkPrice, Name",
    "seats": "NumSeats DESC, Name",
    "reviews": "ReviewCount DESC, Name",
}


def search_cafes(args):
    where, params = [], []
    campus = args.get("campus", "")
    if campus.isdigit():
        where.append("CampusID = %s"); params.append(int(campus))
    q = args.get("q", "").strip()
    if q:
        like = f"%{q}%"
        where.append("""(Name LIKE %s OR Address LIKE %s OR CafeID IN (
                           SELECT m.CafeID FROM Menu m JOIN Drink d ON d.MenuID = m.MenuID
                            WHERE d.Type LIKE %s OR d.Flavor LIKE %s
                           UNION
                           SELECT m.CafeID FROM Menu m JOIN FoodItem f ON f.MenuID = m.MenuID
                            WHERE f.Name LIKE %s))""")
        params += [like] * 5
    if args.get("wifi") == "1":
        where.append("Wifi = 1")
    if args.get("outlets") == "1":
        where.append("Outlets = 1")
    if args.get("vegan") == "1":
        where.append("HasVegan = 1")
    if args.get("work") == "1":                      # "Great for work" chip
        where.append("Wifi = 1 AND Outlets = 1")
    try:
        min_rating = float(args.get("min_rating") or 0)
        if min_rating > 0:
            where.append("Rating >= %s"); params.append(min_rating)
    except ValueError:
        pass
    try:
        max_price = float(args.get("max_price") or 0)
        if max_price > 0:
            where.append("MinDrinkPrice <= %s"); params.append(max_price)
    except ValueError:
        pass
    order = SORTS.get(args.get("sort"), SORTS["rating"])   # whitelist, never user text
    sql = "SELECT * FROM CafeOverview"
    if where:
        sql += " WHERE " + " AND ".join(where)
    sql += " ORDER BY " + order
    rows = query(sql, params)
    for r in rows:
        r["Rating"] = float(r["Rating"]) if r["Rating"] is not None else None
        r["MinDrinkPrice"] = float(r["MinDrinkPrice"]) if r["MinDrinkPrice"] is not None else None
        r["Wifi"], r["Outlets"], r["HasVegan"] = bool(r["Wifi"]), bool(r["Outlets"]), bool(r["HasVegan"])
    decorate(rows)
    if args.get("open") == "1":                      # "Open now" chip (computed from the hours text)
        rows = [r for r in rows if r["OpenNow"]]
    return rows


@app.route("/")
def home():
    campus = request.args.get("campus", "")
    sql = "SELECT * FROM CafeOverview WHERE Rating IS NOT NULL"
    params = []
    if campus.isdigit():
        sql += " AND CampusID = %s"; params.append(int(campus))
    popular = decorate(query(sql + " ORDER BY Rating DESC LIMIT 6", params))
    stats = query("""SELECT (SELECT COUNT(*) FROM Cafes) AS cafes,
                            (SELECT COUNT(*) FROM Review) AS reviews,
                            (SELECT COUNT(*) FROM Drink) + (SELECT COUNT(*) FROM FoodItem) AS menu_items""", one=True)
    return render_template("home.html", popular=popular, campus=campus, stats=stats)


@app.route("/explore")
def explore():
    args = request.args.to_dict()
    args.setdefault("campus", "1")          # the design opens on Main Campus
    return render_template("explore.html", cafes=search_cafes(args), args=args)


@app.route("/about")
def about():
    stats = query("""SELECT (SELECT COUNT(*) FROM Cafes) AS cafes,
                            (SELECT COUNT(*) FROM Review) AS reviews,
                            (SELECT COUNT(*) FROM Customer) AS people""", one=True)
    return render_template("about.html", stats=stats)


@app.route("/api/cafes")
def api_cafes():
    """JSON used by the Explore page to update results as filters change."""
    return jsonify(search_cafes(request.args))


@app.route("/explore/export.csv")
def explore_export():
    rows = search_cafes(request.args)
    cols = ["CafeID", "Name", "CampusName", "Rating", "Address", "OperatingHrs",
            "Wifi", "Outlets", "NumSeats", "MinDrinkPrice", "HasVegan", "ReviewCount"]
    return _csv_response(rows, cols, "yams_cafes.csv")


def _csv_response(rows, cols, filename):
    buf = io.StringIO()
    w = csv.DictWriter(buf, fieldnames=cols, extrasaction="ignore")
    w.writeheader()
    for r in rows:
        # Guard against spreadsheet formula injection in text cells.
        w.writerow({k: ("'" + v if isinstance(v, str) and v[:1] in "=+-@" else v)
                    for k, v in r.items()})
    return Response(buf.getvalue(), mimetype="text/csv",
                    headers={"Content-Disposition": f"attachment; filename={filename}"})


@app.route("/cafe/<int:cafe_id>")
def cafe(cafe_id):
    c = query("SELECT * FROM CafeOverview WHERE CafeID=%s", (cafe_id,), one=True)
    if not c:
        abort(404)
    drinks = query("""SELECT d.* FROM Drink d JOIN Menu m ON m.MenuID = d.MenuID
                       WHERE m.CafeID=%s ORDER BY d.Type, d.Price""", (cafe_id,))
    food = query("""SELECT f.* FROM FoodItem f JOIN Menu m ON m.MenuID = f.MenuID
                     WHERE m.CafeID=%s ORDER BY f.Name""", (cafe_id,))
    reviews = query("""SELECT r.ReviewID, r.ReviewDescription, r.CustomerID, cu.Name
                         FROM Review r JOIN Customer cu ON cu.CustomerID = r.CustomerID
                        WHERE r.CafeID=%s ORDER BY r.ReviewID DESC""", (cafe_id,))
    status = {}
    me = current_user()
    if me:
        status = query("""SELECT
              EXISTS(SELECT 1 FROM Visited WHERE CustomerID=%s AND CafeID=%s) AS visited,
              EXISTS(SELECT 1 FROM WantToTry WHERE CustomerID=%s AND CafeID=%s) AS want,
              EXISTS(SELECT 1 FROM VisitedFavorites WHERE CustomerID=%s AND CafeID=%s) AS fav,
              (SELECT DateVisited FROM Visited WHERE CustomerID=%s AND CafeID=%s) AS visited_on,
              (SELECT ReviewDescription FROM Review WHERE CustomerID=%s AND CafeID=%s) AS my_review,
              EXISTS(SELECT 1 FROM Review WHERE CustomerID=%s AND CafeID=%s) AS has_review""",
                       (me["id"], cafe_id) * 6, one=True)
    decorate([c])
    return render_template("cafe.html", c=c, drinks=drinks, food=food, reviews=reviews,
                           status=status, today=date.today().isoformat())


# ---------------------------------------------------------------- saved lists (add / delete)
def _cafe_action(cafe_id, sql, args, ok_msg):
    if not query("SELECT 1 FROM Cafes WHERE CafeID=%s", (cafe_id,), one=True):
        abort(404)
    try:
        execute(sql, args)
        db().commit()
        flash(ok_msg, "success")
    except pymysql.err.MySQLError as e:
        db().rollback()
        flash(db_error_message(e), "error")
    return redirect(request.form.get("back") or url_for("cafe", cafe_id=cafe_id))


@app.route("/cafe/<int:cafe_id>/want", methods=["POST"])
@login_required
def want_add(cafe_id):
    # Trigger BlockWantToTryIfVisited rejects cafes the user already visited.
    return _cafe_action(cafe_id, "INSERT INTO WantToTry (CustomerID, CafeID, DateAdded) VALUES (%s,%s,CURDATE())",
                        (session["customer_id"], cafe_id), "Added to your want-to-try list.")


@app.route("/cafe/<int:cafe_id>/want/remove", methods=["POST"])
@login_required
def want_remove(cafe_id):
    return _cafe_action(cafe_id, "DELETE FROM WantToTry WHERE CustomerID=%s AND CafeID=%s",
                        (session["customer_id"], cafe_id), "Removed from want-to-try.")


@app.route("/cafe/<int:cafe_id>/visit", methods=["POST"])
@login_required
def visit_add(cafe_id):
    """Mark visited + write the review in one transaction.

    The RemoveFromWantToTry trigger (Milestone 3) deletes the cafe from the
    user's want-to-try list automatically.
    """
    if not query("SELECT 1 FROM Cafes WHERE CafeID=%s", (cafe_id,), one=True):
        abort(404)
    visited_on = request.form.get("date") or date.today().isoformat()
    try:
        if date.fromisoformat(visited_on) > date.today():
            raise ValueError
    except ValueError:
        flash("Pick a visit date that isn't in the future.", "error")
        return redirect(url_for("cafe", cafe_id=cafe_id))
    text = request.form.get("review", "").strip()[:2000]
    me = session["customer_id"]
    try:
        execute("INSERT INTO Visited (CustomerID, CafeID, DateVisited) VALUES (%s,%s,%s)",
                (me, cafe_id, visited_on))
        execute("""INSERT INTO Review (CafeID, CustomerID, ReviewDescription) VALUES (%s,%s,%s)
                   ON DUPLICATE KEY UPDATE ReviewDescription = VALUES(ReviewDescription)""",
                (cafe_id, me, text or None))
        db().commit()
        flash("Marked as visited. Thanks for the review!", "success")
    except pymysql.err.MySQLError as e:
        db().rollback()
        flash(db_error_message(e) if e.args[0] != 1062 else "You already marked this cafe as visited.", "error")
    return redirect(url_for("cafe", cafe_id=cafe_id))


@app.route("/cafe/<int:cafe_id>/visit/remove", methods=["POST"])
@login_required
def visit_remove(cafe_id):
    # Trigger RemoveFavoriteWhenUnvisited also clears the favorite.
    return _cafe_action(cafe_id, "DELETE FROM Visited WHERE CustomerID=%s AND CafeID=%s",
                        (session["customer_id"], cafe_id), "Visit removed.")


@app.route("/cafe/<int:cafe_id>/favorite", methods=["POST"])
@login_required
def fav_add(cafe_id):
    # Trigger RequireVisitBeforeFavorite enforces "favorite only if visited".
    return _cafe_action(cafe_id, "INSERT INTO VisitedFavorites (CustomerID, CafeID, SavedDate) VALUES (%s,%s,CURDATE())",
                        (session["customer_id"], cafe_id), "Added to favorites.")


@app.route("/cafe/<int:cafe_id>/favorite/remove", methods=["POST"])
@login_required
def fav_remove(cafe_id):
    return _cafe_action(cafe_id, "DELETE FROM VisitedFavorites WHERE CustomerID=%s AND CafeID=%s",
                        (session["customer_id"], cafe_id), "Removed from favorites.")


# ---------------------------------------------------------------- reviews (update / delete)
@app.route("/cafe/<int:cafe_id>/review", methods=["POST"])
@login_required
def review_update(cafe_id):
    text = request.form.get("review", "").strip()[:2000]
    # WHERE CustomerID = the signed-in user: you can only edit your own review.
    with db().cursor() as cur:
        n = cur.execute("UPDATE Review SET ReviewDescription=%s WHERE CafeID=%s AND CustomerID=%s",
                        (text or None, cafe_id, session["customer_id"]))
    db().commit()
    flash("Review updated." if n else "Nothing to update.", "success" if n else "info")
    return redirect(url_for("cafe", cafe_id=cafe_id))


@app.route("/review/<int:review_id>/delete", methods=["POST"])
@login_required
def review_delete(review_id):
    r = query("SELECT CafeID, CustomerID FROM Review WHERE ReviewID=%s", (review_id,), one=True)
    if not r:
        abort(404)
    if r["CustomerID"] != session["customer_id"] and not session.get("is_admin"):
        abort(403)   # only the author (or an admin) may delete a review
    execute("DELETE FROM Review WHERE ReviewID=%s", (review_id,))
    db().commit()
    flash("Review deleted.", "success")
    return redirect(url_for("cafe", cafe_id=r["CafeID"]))


# ---------------------------------------------------------------- saved page
SAVED_SORTS = {"recent": "SavedOn DESC, Name", "name": "Name", "rating": "Rating IS NULL, Rating DESC, Name"}


def saved_rows(customer_id, tab, q="", sort="recent"):
    parts = {
        "visited": "SELECT CafeID, DateVisited AS SavedOn, 'Visited' AS List FROM Visited WHERE CustomerID=%s",
        "want": "SELECT CafeID, DateAdded AS SavedOn, 'Want to try' AS List FROM WantToTry WHERE CustomerID=%s",
        "favorites": "SELECT CafeID, SavedDate AS SavedOn, 'Favorite' AS List FROM VisitedFavorites WHERE CustomerID=%s",
    }
    if tab in parts:
        inner, params = parts[tab], [customer_id]
    else:   # "all": each cafe once, with every list it's on
        inner = " UNION ALL ".join(parts.values())
        params = [customer_id] * 3
        inner = f"""SELECT CafeID, MAX(SavedOn) AS SavedOn,
                           GROUP_CONCAT(DISTINCT List ORDER BY List SEPARATOR ', ') AS List
                      FROM ({inner}) x GROUP BY CafeID"""
    sql = f"""SELECT o.*, s.SavedOn, s.List,
                     (SELECT r.ReviewDescription FROM Review r
                       WHERE r.CafeID = o.CafeID AND r.CustomerID = %s) AS MyReview
                FROM ({inner}) s
                JOIN CafeOverview o ON o.CafeID = s.CafeID"""
    params = [customer_id] + params
    if q:
        sql += " WHERE o.Name LIKE %s"
        params.append(f"%{q}%")
    sql += " ORDER BY " + SAVED_SORTS.get(sort, SAVED_SORTS["recent"])
    return decorate(query(sql, params))


@app.route("/saved")
@login_required
def saved():
    me = session["customer_id"]
    tab = request.args.get("tab", "all")
    if tab not in ("all", "visited", "want", "favorites"):
        tab = "all"
    q = request.args.get("q", "").strip()
    sort = request.args.get("sort", "recent")
    counts = query("""SELECT
        (SELECT COUNT(*) FROM Visited WHERE CustomerID=%s) AS visited,
        (SELECT COUNT(*) FROM WantToTry WHERE CustomerID=%s) AS want,
        (SELECT COUNT(*) FROM VisitedFavorites WHERE CustomerID=%s) AS favorites,
        (SELECT COUNT(DISTINCT CafeID) FROM (
            SELECT CafeID FROM Visited WHERE CustomerID=%s
            UNION SELECT CafeID FROM WantToTry WHERE CustomerID=%s
            UNION SELECT CafeID FROM VisitedFavorites WHERE CustomerID=%s) u) AS `all`""",
                   (me,) * 6, one=True)
    return render_template("saved.html", rows=saved_rows(me, tab, q, sort), tab=tab, q=q,
                           sort=sort, counts=counts)


@app.route("/saved/export.<fmt>")
@login_required
def saved_export(fmt):
    rows = saved_rows(session["customer_id"], request.args.get("tab", "all"))
    cols = ["Name", "List", "SavedOn", "CampusName", "Address", "Rating", "OperatingHrs"]
    if fmt == "csv":
        return _csv_response(rows, cols, "my_yams_saved.csv")
    if fmt == "json":
        out = [{k: (str(r[k]) if r[k] is not None else None) for k in cols} for r in rows]
        resp = jsonify(out)
        resp.headers["Content-Disposition"] = "attachment; filename=my_yams_saved.json"
        return resp
    abort(404)


# ---------------------------------------------------------------- people & profile
def profile_data(customer_id):
    user = query("SELECT CustomerID, Name FROM Customer WHERE CustomerID=%s", (customer_id,), one=True)
    if not user:
        abort(404)
    stats = query("""SELECT
        (SELECT COUNT(*) FROM Follow WHERE FollowingID=%s) AS followers,
        (SELECT COUNT(*) FROM Follow WHERE FollowerID=%s) AS following,
        (SELECT COUNT(*) FROM Visited WHERE CustomerID=%s) AS visited,
        (SELECT COUNT(*) FROM VisitedFavorites WHERE CustomerID=%s) AS favorites,
        (SELECT COUNT(*) FROM WantToTry WHERE CustomerID=%s) AS want""", (customer_id,) * 5, one=True)
    saved_all = saved_rows(customer_id, "all")
    recent = saved_all[:4]
    stats["saved"] = len(saved_all)
    # "Preferred amenities": how many of this person's saved cafes have each one.
    amenities = [
        ("wifi", "Reliable Wi-Fi", sum(1 for c in saved_all if c["Wifi"])),
        ("outlet", "Power outlets", sum(1 for c in saved_all if c["Outlets"])),
        ("leaf", "Vegan bites", sum(1 for c in saved_all if c["HasVegan"])),
        ("seat", "Plenty of seating", sum(1 for c in saved_all if (c["NumSeats"] or 0) >= 30)),
    ]
    reviews = query("""SELECT r.ReviewID, r.ReviewDescription, c.CafeID, c.Name
                         FROM Review r JOIN Cafes c ON c.CafeID = r.CafeID
                        WHERE r.CustomerID=%s ORDER BY r.ReviewID DESC""", (customer_id,))
    followers = query("""SELECT c.CustomerID, c.Name, f.FollowDate FROM Follow f
                          JOIN Customer c ON c.CustomerID = f.FollowerID
                         WHERE f.FollowingID=%s ORDER BY f.FollowDate DESC""", (customer_id,))
    following = query("""SELECT c.CustomerID, c.Name, f.FollowDate FROM Follow f
                          JOIN Customer c ON c.CustomerID = f.FollowingID
                         WHERE f.FollowerID=%s ORDER BY f.FollowDate DESC""", (customer_id,))
    return dict(user=user, stats=stats, recent=recent, reviews=reviews, amenities=amenities,
                followers=followers, following=following)


@app.route("/profile")
@login_required
def profile():
    me = session["customer_id"]
    email = query("SELECT Email FROM Login WHERE CustomerID=%s", (me,), one=True)
    return render_template("profile.html", own=True, email=email["Email"] if email else "",
                           **profile_data(me))


@app.route("/user/<int:customer_id>")
@login_required
def user_profile(customer_id):
    if customer_id == session["customer_id"]:
        return redirect(url_for("profile"))
    i_follow = query("SELECT 1 FROM Follow WHERE FollowerID=%s AND FollowingID=%s",
                     (session["customer_id"], customer_id), one=True)
    # Note: other users' emails are never shown.
    return render_template("profile.html", own=False, i_follow=bool(i_follow),
                           **profile_data(customer_id))


@app.route("/people")
@login_required
def people():
    q = request.args.get("q", "").strip()
    me = session["customer_id"]
    sql = """SELECT c.CustomerID, c.Name,
                    (SELECT COUNT(*) FROM Follow f WHERE f.FollowingID = c.CustomerID) AS followers,
                    EXISTS(SELECT 1 FROM Follow f WHERE f.FollowerID=%s AND f.FollowingID=c.CustomerID) AS i_follow
               FROM Customer c WHERE c.CustomerID <> %s"""
    params = [me, me]
    if q:
        sql += " AND c.Name LIKE %s"; params.append(f"%{q}%")
    sql += " ORDER BY SUBSTRING_INDEX(c.Name, ' ', -1), c.Name"   # A to Z by last name
    return render_template("people.html", people=query(sql, params), q=q)


@app.route("/user/<int:customer_id>/follow", methods=["POST"])
@login_required
def follow(customer_id):
    try:
        execute("INSERT INTO Follow (FollowerID, FollowingID, FollowDate) VALUES (%s,%s,CURDATE())",
                (session["customer_id"], customer_id))
        db().commit()
        flash("Following!", "success")
    except pymysql.err.MySQLError as e:
        db().rollback()
        flash(db_error_message(e) if e.args[0] != 1452 else "That user doesn't exist.", "error")
    return redirect(safe_next(request.form.get("back")) if request.form.get("back")
                    else url_for("user_profile", customer_id=customer_id))


@app.route("/user/<int:customer_id>/unfollow", methods=["POST"])
@login_required
def unfollow(customer_id):
    execute("DELETE FROM Follow WHERE FollowerID=%s AND FollowingID=%s",
            (session["customer_id"], customer_id))
    db().commit()
    flash("Unfollowed.", "info")
    return redirect(safe_next(request.form.get("back")) if request.form.get("back")
                    else url_for("user_profile", customer_id=customer_id))


@app.route("/profile/name", methods=["POST"])
@login_required
def profile_name():
    name = request.form.get("name", "").strip()
    if not name or len(name) > 100:
        flash("Enter a name up to 100 characters.", "error")
    else:
        execute("UPDATE Customer SET Name=%s WHERE CustomerID=%s", (name, session["customer_id"]))
        db().commit()
        session["name"] = name
        flash("Name updated.", "success")
    return redirect(url_for("profile"))


def _password_ok(password):
    row = query("SELECT Password FROM Login WHERE CustomerID=%s", (session["customer_id"],), one=True)
    return bool(row) and check_password_hash(row["Password"], password)


@app.route("/profile/password", methods=["POST"])
@login_required
def profile_password():
    new = request.form.get("new", "")
    if not _password_ok(request.form.get("current", "")):
        flash("Current password is incorrect.", "error")
    elif len(new) < MIN_PASSWORD_LEN:
        flash(f"New password must be at least {MIN_PASSWORD_LEN} characters.", "error")
    elif new != request.form.get("confirm", ""):
        flash("New passwords don't match.", "error")
    else:
        execute("UPDATE Login SET Password=%s WHERE CustomerID=%s",
                (generate_password_hash(new), session["customer_id"]))
        db().commit()
        flash("Password changed.", "success")
    return redirect(url_for("profile"))


@app.route("/profile/delete", methods=["POST"])
@login_required
def profile_delete():
    if not _password_ok(request.form.get("password", "")):
        flash("Password is incorrect. Your account was not deleted.", "error")
        return redirect(url_for("profile"))
    # The app's DB account has no DELETE on Customer/Login; it may only call this procedure.
    with db().cursor() as cur:
        cur.callproc("DeleteCustomerAccount", (session["customer_id"],))
    db().commit()
    session.clear()
    flash("Your account and all of its data were deleted.", "info")
    return redirect(url_for("home"))


# ---------------------------------------------------------------- admin
@app.route("/admin/cafe/<int:cafe_id>", methods=["GET", "POST"])
@admin_required
def admin_cafe(cafe_id):
    c = query("SELECT * FROM Cafes WHERE CafeID=%s", (cafe_id,), one=True, admin=True)
    if not c:
        abort(404)
    if request.method == "POST":
        rating = request.form.get("rating", "").strip()
        seats = request.form.get("seats", "").strip()
        try:
            execute("""UPDATE Cafes SET Rating=%s, OperatingHrs=%s, NumSeats=%s, Wifi=%s, Outlets=%s
                        WHERE CafeID=%s""",
                    (rating or None, request.form.get("hours", "").strip()[:255] or None,
                     int(seats) if seats.isdigit() else None,
                     1 if request.form.get("wifi") else 0, 1 if request.form.get("outlets") else 0,
                     cafe_id), admin=True)
            for key, val in request.form.items():
                m = re.fullmatch(r"(drink|food)_(\d+)", key)
                if m and val.strip():
                    table, idcol = ("Drink", "DrinkID") if m[1] == "drink" else ("FoodItem", "FoodID")
                    execute(f"""UPDATE {table} t JOIN Menu m ON m.MenuID = t.MenuID
                                   SET t.Price=%s WHERE t.{idcol}=%s AND m.CafeID=%s""",
                            (val.strip(), int(m[2]), cafe_id), admin=True)
            db(admin=True).commit()
            flash("Cafe updated.", "success")
            return redirect(url_for("cafe", cafe_id=cafe_id))
        except pymysql.err.MySQLError as e:
            db(admin=True).rollback()   # CHECK (Rating 0-5) violations land here
            flash(db_error_message(e), "error")
            c = {**c, "Rating": rating}
    drinks = query("""SELECT d.* FROM Drink d JOIN Menu m ON m.MenuID=d.MenuID WHERE m.CafeID=%s""",
                   (cafe_id,), admin=True)
    food = query("""SELECT f.* FROM FoodItem f JOIN Menu m ON m.MenuID=f.MenuID WHERE m.CafeID=%s""",
                 (cafe_id,), admin=True)
    return render_template("admin_cafe.html", c=c, drinks=drinks, food=food)


@app.errorhandler(403)
def forbidden(e):
    return render_template("error.html", code=403, message="You don't have access to that page."), 403


@app.errorhandler(404)
def not_found(e):
    return render_template("error.html", code=404, message="We couldn't find that page."), 404


@app.errorhandler(400)
def bad_request(e):
    return render_template("error.html", code=400, message=e.description), 400


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("PORT", 5001)), debug=False, threaded=True)
