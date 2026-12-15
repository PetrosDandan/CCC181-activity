import os
from datetime import timedelta, timezone

from dotenv import load_dotenv
from flask import Flask, abort, flash, redirect, render_template, request, url_for
from flask_migrate import Migrate
from sqlalchemy import and_, func, or_
from sqlalchemy.exc import IntegrityError

from models import Service, Ticket, User, db

load_dotenv()

app = Flask(__name__)
app.secret_key = os.environ["SECRET_KEY"]
app.config["SQLALCHEMY_DATABASE_URI"] = os.environ["DATABASE_URL"]
app.config["SQLALCHEMY_ECHO"] = os.environ.get("SQLALCHEMY_ECHO") == "1"

db.init_app(app)
migrate = Migrate(app, db)

STAFF_ACTIONS = {"call": "called", "serve": "served", "no-show": "no-show"}
PH_TIME = timezone(timedelta(hours=8))


def all_services():
    return db.session.scalars(db.select(Service).order_by(Service.name)).all()


def active_services():
    stmt = db.select(Service).filter_by(active=True).order_by(Service.name)
    return db.session.scalars(stmt).all()


def people_ahead(ticket):
    earlier = or_(
        Ticket.created_at < ticket.created_at,
        and_(Ticket.created_at == ticket.created_at, Ticket.id < ticket.id),
    )
    if ticket.priority:
        priority_order = and_(Ticket.priority.is_(True), earlier)
    else:
        priority_order = or_(
            Ticket.priority.is_(True),
            and_(Ticket.priority.is_(False), earlier),
        )
    stmt = (
        db.select(func.count())
        .select_from(Ticket)
        .where(
            Ticket.service_id == ticket.service_id,
            Ticket.status == "waiting",
            priority_order,
        )
    )
    return db.session.scalar(stmt) or 0


@app.template_filter("local")
def local_time(value):
    return value.astimezone(PH_TIME).strftime("%b %d, %I:%M %p") if value else ""


@app.get("/")
def index():
    return render_template("index.html")


@app.get("/join")
def join_form():
    return render_template("join.html", services=active_services(), form={}, errors={})


@app.post("/join")
def join():
    form = request.form
    name = form.get("name", "").strip()
    email = form.get("email", "").strip().lower()
    service_id = form.get("service_id", type=int)
    service = db.session.get(Service, service_id) if service_id else None
    pickup = form.get("pickup", "").strip()
    dietary_note = form.get("dietary_note", "").strip()
    priority = form.get("priority") == "on"

    errors = {}
    if not name or len(name) > 80:
        errors["name"] = "Enter your name (up to 80 characters)."
    if "@" not in email or "." not in email or len(email) > 120:
        errors["email"] = "Enter a valid email address (up to 120 characters)."
    if service is None or not service.active:
        errors["service_id"] = "Choose an active service."
    if pickup not in ("Takeaway", "Eat here"):
        errors["pickup"] = "Choose where you plan to eat."
    if len(dietary_note) > 120:
        errors["dietary_note"] = "Keep your dietary note to 120 characters or fewer."

    if errors:
        flash("Please fix the highlighted fields.", "danger")
        return render_template(
            "join.html",
            services=active_services(),
            form=form,
            errors=errors,
        ), 400

    user = db.session.scalar(db.select(User).filter_by(email=email))
    if user is None:
        user = User(name=name, email=email)
    else:
        user.name = name
    ticket = Ticket(
        user=user,
        service=service,
        pickup=pickup,
        dietary_note=dietary_note,
        priority=priority,
    )
    db.session.add(ticket)

    try:
        db.session.commit()
    except IntegrityError:
        db.session.rollback()
        flash("Your ticket could not be saved. Please check your details and try again.", "danger")
        return render_template(
            "join.html",
            services=active_services(),
            form=form,
            errors={},
        ), 409

    flash(f"You joined the queue. Your ticket is #{ticket.id}.", "success")
    return redirect(url_for("ticket", ticket_id=ticket.id))


@app.get("/queue/<int:ticket_id>")
def ticket(ticket_id):
    ticket_record = db.get_or_404(Ticket, ticket_id)
    return render_template(
        "ticket.html",
        ticket=ticket_record,
        service=ticket_record.service,
        ahead=people_ahead(ticket_record),
    )


@app.post("/queue/<int:ticket_id>/leave")
def leave_queue(ticket_id):
    ticket_record = db.get_or_404(Ticket, ticket_id)
    if ticket_record.status == "waiting":
        ticket_record.status = "left"
        db.session.commit()
        flash(f"Ticket #{ticket_id} left the queue.", "info")
    else:
        flash("Only a waiting ticket can leave the queue.", "warning")
    return redirect(url_for("ticket", ticket_id=ticket_id))


@app.get("/queue/<int:ticket_id>/status.json")
def ticket_status(ticket_id):
    ticket_record = db.get_or_404(Ticket, ticket_id)
    return {"status": ticket_record.status, "ahead": people_ahead(ticket_record)}


@app.get("/staff")
def staff_dashboard():
    service_id = request.args.get("service_id", type=int)
    stmt = (
        db.select(Ticket)
        .where(Ticket.status.in_(("waiting", "called")))
        .order_by(Ticket.priority.desc(), Ticket.created_at, Ticket.id)
    )
    if service_id:
        stmt = stmt.where(Ticket.service_id == service_id)
    queue = db.session.scalars(stmt).all()

    waiting_stmt = (
        db.select(Ticket)
        .where(Ticket.status == "waiting")
        .order_by(Ticket.priority.desc(), Ticket.created_at, Ticket.id)
    )
    if service_id:
        waiting_stmt = waiting_stmt.where(Ticket.service_id == service_id)
    next_ticket = db.session.scalar(waiting_stmt.limit(1))

    counts = {
        service.id: db.session.scalar(
            db.select(func.count())
            .select_from(Ticket)
            .where(Ticket.service_id == service.id, Ticket.status == "waiting")
        )
        for service in all_services()
    }
    return render_template(
        "staff.html",
        queue=queue,
        services=all_services(),
        counts=counts,
        selected=service_id,
        next_ticket=next_ticket,
    )


@app.post("/staff/tickets/<int:ticket_id>/<action>")
def staff_action(ticket_id, action):
    new_status = STAFF_ACTIONS.get(action)
    if new_status is None:
        abort(404)

    ticket_record = db.get_or_404(Ticket, ticket_id)
    if new_status == "called" and ticket_record.status != "waiting":
        flash("Only a waiting ticket can be called.", "warning")
    elif new_status in ("served", "no-show") and ticket_record.status != "called":
        flash("Only a called ticket can be marked served or no-show.", "warning")
    else:
        ticket_record.status = new_status
        if new_status == "called":
            ticket_record.called_at = func.now()
        db.session.commit()
        flash(f"Ticket #{ticket_id} marked {new_status}.", "info")
    service_id = request.form.get("service_id", type=int)
    return redirect(
        url_for("staff_dashboard", service_id=service_id)
        if service_id else url_for("staff_dashboard")
    )


@app.post("/staff/tickets/<int:ticket_id>/delete")
def delete_ticket(ticket_id):
    ticket_record = db.get_or_404(Ticket, ticket_id)
    db.session.delete(ticket_record)
    db.session.commit()
    flash(f"Ticket #{ticket_id} was permanently deleted.", "warning")
    service_id = request.form.get("service_id", type=int)
    return redirect(
        url_for("staff_dashboard", service_id=service_id)
        if service_id else url_for("staff_dashboard")
    )


@app.get("/staff/services")
def services_list():
    services = all_services()
    counts = {
        service.id: db.session.scalar(
            db.select(func.count())
            .select_from(Ticket)
            .where(Ticket.service_id == service.id)
        )
        for service in services
    }
    return render_template("services.html", services=services, counts=counts)


@app.post("/staff/services")
def service_create():
    name = request.form.get("name", "").strip()
    minutes = request.form.get("avg_minutes", type=int)
    if not name or len(name) > 60 or not minutes or minutes <= 0:
        flash("Enter a name (up to 60 characters) and minutes greater than 0.", "danger")
        return redirect(url_for("services_list"))

    db.session.add(Service(name=name, avg_minutes=minutes))
    try:
        db.session.commit()
        flash(f"Service “{name}” added.", "success")
    except IntegrityError:
        db.session.rollback()
        flash(f"A service named “{name}” already exists.", "danger")
    return redirect(url_for("services_list"))


@app.post("/staff/services/<int:service_id>/edit")
def service_edit(service_id):
    service = db.get_or_404(Service, service_id)
    name = request.form.get("name", "").strip()
    minutes = request.form.get("avg_minutes", type=int)
    if not name or len(name) > 60 or not minutes or minutes <= 0:
        flash("Enter a name (up to 60 characters) and minutes greater than 0.", "danger")
        return redirect(url_for("services_list"))

    service.name = name
    service.avg_minutes = minutes
    service.active = request.form.get("active") == "on"
    try:
        db.session.commit()
        flash(f"Service “{service.name}” updated.", "success")
    except IntegrityError:
        db.session.rollback()
        flash(f"A service named “{name}” already exists.", "danger")
    return redirect(url_for("services_list"))


@app.post("/staff/services/<int:service_id>/delete")
def service_delete(service_id):
    service = db.get_or_404(Service, service_id)
    if service.tickets:
        flash(f"“{service.name}” has tickets, so it cannot be deleted. Turn it off instead.", "danger")
        return redirect(url_for("services_list"))
    db.session.delete(service)
    try:
        db.session.commit()
    except IntegrityError:
        db.session.rollback()
        flash("This service received a ticket and cannot be deleted. Turn it off instead.", "danger")
        return redirect(url_for("services_list"))
    flash(f"Service “{service.name}” deleted.", "warning")
    return redirect(url_for("services_list"))


@app.errorhandler(404)
def not_found(error):
    return render_template("404.html"), 404


@app.cli.command("seed")
def seed():
    starting = [
        ("Breakfast pickup", 10),
        ("Lunch pickup", 15),
        ("Coffee and snacks", 5),
    ]
    for name, minutes in starting:
        exists = db.session.scalar(db.select(Service).filter_by(name=name))
        if exists is None:
            db.session.add(Service(name=name, avg_minutes=minutes))
    db.session.commit()
    print("Services are ready.")
