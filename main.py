
from flask import Flask, render_template, request, redirect, url_for, session
from werkzeug.security import generate_password_hash, check_password_hash
from mysql.connector import Error

from app.database.db_connection import get_db_connection
from app.services.ai_service import generate_ai_response
from config import SECRET_KEY

app = Flask(
    __name__,
    template_folder="app/templates",
    static_folder="app/static"
)

app.secret_key = SECRET_KEY


#
# HOME PAGE
@app.route("/", methods=["GET", "POST"])
def home():

    if "user_id" not in session:
        return redirect(url_for("login"))

    answer = ""

    if request.method == "POST":

        question = request.form.get("question", "").strip()

        if question:
            try:
                answer = generate_ai_response(question)
            except Exception as e:
                answer = f"Error: {e}"

    return render_template(
        "index.html",
        answer=answer
    )

# USER REGISTRATION
@app.route("/register", methods=["GET", "POST"])
def register():

    error = None

    if request.method == "POST":

        full_name = request.form.get("full_name", "").strip()
        email = request.form.get("email", "").strip().lower()
        password = request.form.get("password", "")
        confirm_password = request.form.get("confirm_password", "")

        if not full_name or not email or not password:
            error = "Please fill all required fields."

        elif len(password) < 8:
            error = "Password must contain at least 8 characters."

        elif password != confirm_password:
            error = "Passwords do not match."

        else:

            password_hash = generate_password_hash(password)
            connection = get_db_connection()

            if connection is None:
                error = "Database connection failed."

            else:
                cursor = None

                try:
                    cursor = connection.cursor()

                    query = """
                        INSERT INTO users
                        (full_name, email, password_hash)
                        VALUES (%s, %s, %s)
                    """

                    cursor.execute(
                        query,
                        (full_name, email, password_hash)
                    )

                    connection.commit()

                    return redirect(url_for("login"))

                except Error as e:

                    connection.rollback()

                    if e.errno == 1062:
                        error = "This email is already registered."
                    else:
                        print("Registration Error:", e)
                        error = "Registration failed. Please try again."

                finally:

                    if cursor:
                        cursor.close()

                    connection.close()

    return render_template("register.html", error=error)


# USER LOGIN
@app.route("/login", methods=["GET", "POST"])
def login():

    error = None

    if request.method == "POST":

        email = request.form.get("email", "").strip().lower()
        password = request.form.get("password", "")

        connection = get_db_connection()

        if connection is None:
            error = "Database connection failed."

        else:
            cursor = None

            try:
                cursor = connection.cursor()

                query = """
                    SELECT user_id, full_name, email,
                           password_hash, status
                    FROM users
                    WHERE email = %s
                """

                cursor.execute(query, (email,))
                user = cursor.fetchone()

                if user is None:
                    error = "Invalid email or password."

                elif str(user[4]).lower() != "active":
                    error = "Your account is inactive."

                elif not check_password_hash(user[3], password):
                    error = "Invalid email or password."

                else:

                    session.clear()

                    session["user_id"] = user[0]
                    session["full_name"] = user[1]
                    session["email"] = user[2]

                    cursor.execute(
                        """
                        UPDATE users
                        SET last_login_at = NOW()
                        WHERE user_id = %s
                        """,
                        (user[0],)
                    )

                    connection.commit()

                    return redirect(url_for("dashboard"))

            except Error as e:

                print("Login Error:", e)
                error = "Something went wrong. Please try again."

            finally:

                if cursor:
                    cursor.close()

                connection.close()

    return render_template("login.html", error=error)

# USER DASHBOARD
@app.route("/dashboard")
def dashboard():

    if "user_id" not in session:
        return redirect(url_for("login"))

    stats = {
        "total": 0,
        "completed": 0,
        "active": 0,
        "reports": 0
    }

    recent_missions = []

    connection = get_db_connection()

    if connection is not None:
        cursor = None

        try:
            cursor = connection.cursor(dictionary=True)

            cursor.execute("""
                SELECT
                    COUNT(*) AS total,
                    COALESCE(SUM(LOWER(status) = 'completed'), 0) AS completed,
                    COALESCE(SUM(LOWER(status) IN (
                        'pending', 'planning', 'researching',
                        'analyzing', 'writing'
                    )), 0) AS active
                FROM research_missions
                WHERE user_id = %s
            """, (session["user_id"],))

            result = cursor.fetchone()

            if result:
                stats.update(result)

            cursor.execute("""
                SELECT COUNT(*) AS reports
                FROM research_reports r
                JOIN research_missions m
                ON r.mission_id = m.mission_id
                WHERE m.user_id = %s
            """, (session["user_id"],))

            stats["reports"] = cursor.fetchone()["reports"]

            cursor.execute("""
                SELECT mission_id, mission_title, status, created_at
                FROM research_missions
                WHERE user_id = %s
                ORDER BY created_at DESC
                LIMIT 5
            """, (session["user_id"],))

            recent_missions = cursor.fetchall()

        except Error as e:
            print("Dashboard Error:", e)

        finally:
            if cursor:
                cursor.close()
            connection.close()

    return render_template(
        "dashboard.html",
        stats=stats,
        recent_missions=recent_missions
    )
# USER LOGOUT
@app.route("/logout")
def logout():
    session.clear()
    return redirect(url_for("login"))

if __name__ == "__main__":
    app.run(debug=True)
