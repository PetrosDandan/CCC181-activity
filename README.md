# CampusQueue

CampusQueue is a cafeteria queue management app for students and staff. Customers join a breakfast, lunch, or coffee-and-snacks line, follow their ticket position, and leave the queue if needed. Staff can filter the queue by service, call the next ticket, mark it served, or mark it as no-show. Priority tickets are displayed first.

## Run

```powershell
py -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
flask --app app run --debug
```

The staff dashboard is intentionally open for this week. It is available at `/staff`.
