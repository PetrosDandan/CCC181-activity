from flask import Flask, abort, flash, redirect, render_template, request, url_for

app = Flask(__name__)
app.secret_key = "dev-only-change-me"

SERVICES = [
    {"id": 1, "name": "Breakfast pickup"},
    {"id": 2, "name": "Lunch pickup"},
    {"id": 3, "name": "Coffee and snacks"},
]

TICKETS = [
    {"number": 1, "name": "Mika", "email": "mika@example.edu", "service_id": 2, "pickup": "Takeaway", "dietary_note": "", "priority": False, "status": "waiting"},
    {"number": 2, "name": "Luis", "email": "luis@example.edu", "service_id": 1, "pickup": "Eat here", "dietary_note": "No nuts", "priority": False, "status": "waiting"},
]


@app.get("/")
def index():
    return render_template("index.html")


@app.get("/join")
def join_form():
    return render_template("join.html", services=SERVICES, form={}, errors={})


@app.post("/join")
def join():
    form = request.form
    name = form.get("name", "").strip()
    email = form.get("email", "").strip().lower()
    service_id = form.get("service_id", type=int)
    pickup = form.get("pickup", "").strip()
    dietary_note = form.get("dietary_note", "").strip()
    priority = form.get("priority") == "on"
    errors = {}

    if not name:
        errors["name"] = "Enter your name."
    if "@" not in email or "." not in email:
        errors["email"] = "Enter a valid email address."
    if service_id not in [service["id"] for service in SERVICES]:
        errors["service_id"] = "Choose a service."
    if pickup not in ("Takeaway", "Eat here"):
        errors["pickup"] = "Choose where you plan to eat."

    if errors:
        flash("Please fix the highlighted fields.", "danger")
        return render_template(
            "join.html",
            services=SERVICES,
            form=form,
            errors=errors,
        ), 400

    number = TICKETS[-1]["number"] + 1 if TICKETS else 1
    TICKETS.append({
        "number": number,
        "name": name,
        "email": email,
        "service_id": service_id,
        "pickup": pickup,
        "dietary_note": dietary_note,
        "priority": priority,
        "status": "waiting",
    })
    flash(f"You joined the queue. Your ticket is #{number}.", "success")
    return redirect(url_for("ticket", ticket_id=number))


@app.get("/queue/<int:ticket_id>")
def ticket(ticket_id):
    ticket_record = next((ticket for ticket in TICKETS if ticket["number"] == ticket_id), None)
    if ticket_record is None:
        abort(404)

    ahead = [
        waiting_ticket
        for waiting_ticket in TICKETS
        if waiting_ticket["service_id"] == ticket_record["service_id"]
        and waiting_ticket["status"] == "waiting"
        and waiting_ticket["number"] < ticket_record["number"]
    ]
    service = next(service for service in SERVICES if service["id"] == ticket_record["service_id"])
    return render_template("ticket.html", ticket=ticket_record, service=service, ahead=len(ahead))


@app.post("/queue/<int:ticket_id>/leave")
def leave_queue(ticket_id):
    ticket_record = next((ticket for ticket in TICKETS if ticket["number"] == ticket_id), None)
    if ticket_record is None:
        abort(404)
    ticket_record["status"] = "no-show"
    flash(f"Ticket #{ticket_id} was removed from the queue.", "info")
    return redirect(url_for("index"))


@app.get("/queue/<int:ticket_id>/status.json")
def ticket_status(ticket_id):
    ticket_record = next((ticket for ticket in TICKETS if ticket["number"] == ticket_id), None)
    if ticket_record is None:
        abort(404)
    ahead = sum(
        1
        for waiting_ticket in TICKETS
        if waiting_ticket["service_id"] == ticket_record["service_id"]
        and waiting_ticket["status"] == "waiting"
        and waiting_ticket["number"] < ticket_record["number"]
    )
    return {"status": ticket_record["status"], "ahead": ahead}


@app.get("/staff")
def staff_dashboard():
    service_id = request.args.get("service_id", type=int)
    queue = [ticket for ticket in TICKETS if ticket["status"] in ("waiting", "called")]
    if service_id:
        queue = [ticket for ticket in queue if ticket["service_id"] == service_id]
    queue.sort(key=lambda ticket: (not ticket["priority"], ticket["number"]))

    names = {service["id"]: service["name"] for service in SERVICES}
    counts = {
        service["id"]: sum(
            1 for ticket in TICKETS
            if ticket["service_id"] == service["id"]
            and ticket["status"] in ("waiting", "called")
        )
        for service in SERVICES
    }
    return render_template(
        "staff.html",
        queue=queue,
        services=SERVICES,
        names=names,
        counts=counts,
        selected=service_id,
    )


@app.post("/staff/tickets/<int:ticket_id>/<action>")
def staff_action(ticket_id, action):
    new_status = {"call": "called", "serve": "served", "no-show": "no-show"}.get(action)
    ticket_record = next((ticket for ticket in TICKETS if ticket["number"] == ticket_id), None)
    if ticket_record is None or new_status is None:
        abort(404)
    ticket_record["status"] = new_status
    flash(f"Ticket #{ticket_id} marked {new_status}.", "info")
    service_id = request.form.get("service_id", type=int)
    return redirect(url_for("staff_dashboard", service_id=service_id) if service_id else url_for("staff_dashboard"))


@app.errorhandler(404)
def not_found(error):
    return render_template("404.html"), 404
