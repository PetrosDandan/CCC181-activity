import os
from threading import Barrier, Thread
import unittest
from uuid import uuid4

test_database_url = os.environ.get("TEST_DATABASE_URL")
if not test_database_url:
    raise RuntimeError(
        "Set TEST_DATABASE_URL to an isolated PostgreSQL database before running tests."
    )
os.environ["DATABASE_URL"] = test_database_url

from app import app
from models import Service, Ticket, User, db


class ApiTests(unittest.TestCase):
    def setUp(self):
        app.config.update(TESTING=True)
        self.client = app.test_client()
        self.token = uuid4().hex
        self.prefix = f"API test {self.token}"
        with app.app_context():
            service = Service(name=self.prefix, avg_minutes=5)
            db.session.add(service)
            db.session.commit()
            self.service_id = service.id

    def tearDown(self):
        with app.app_context():
            service_ids = db.session.scalars(
                db.select(Service.id).where(Service.name.like(f"{self.prefix}%"))
            ).all()
            if service_ids:
                db.session.execute(
                    db.delete(Ticket).where(Ticket.service_id.in_(service_ids))
                )
                db.session.execute(
                    db.delete(Service).where(Service.id.in_(service_ids))
                )
            users = db.session.scalars(
                db.select(User).where(User.email.like(f"api-{self.token}%"))
            ).all()
            for user in users:
                db.session.delete(user)
            db.session.commit()
            db.session.remove()

    def make_ticket(self, *, name="Queue Guest", priority=False):
        return self.client.post(
            "/api/v1/tickets",
            json={
                "name": name,
                "email": f"api-{self.token}-{name.lower().replace(' ', '-')}@example.test",
                "service_id": self.service_id,
                "pickup": "Takeaway",
                "priority": priority,
            },
        )

    def test_create_read_and_prioritized_position(self):
        regular = self.make_ticket(name="Regular Guest").get_json()
        priority = self.make_ticket(name="Priority Guest", priority=True).get_json()
        regular = self.client.get(f"/api/v1/tickets/{regular['id']}").get_json()
        priority = self.client.get(f"/api/v1/tickets/{priority['id']}").get_json()

        self.assertEqual(regular["position"], 2)
        self.assertEqual(priority["position"], 1)
        self.assertNotIn("email", regular)
        self.assertEqual(
            self.client.get(f"/api/v1/tickets/{regular['id']}").status_code,
            200,
        )
        listing = self.client.get(
            f"/api/v1/tickets?service_id={self.service_id}&limit=1"
        ).get_json()
        self.assertEqual(listing["total"], 2)
        self.assertEqual(listing["items"][0]["id"], priority["id"])
        self.assertEqual(listing["items"][0]["position"], 1)

    def test_call_next_advances_once_in_priority_order(self):
        regular = self.make_ticket(name="Regular Guest").get_json()
        priority = self.make_ticket(name="Priority Guest", priority=True).get_json()
        endpoint = f"/api/v1/services/{self.service_id}/call-next"

        first = self.client.post(endpoint)
        second = self.client.post(endpoint)
        empty = self.client.post(endpoint)

        self.assertEqual(first.status_code, 200)
        self.assertEqual(first.get_json()["id"], priority["id"])
        self.assertEqual(second.get_json()["id"], regular["id"])
        self.assertEqual(empty.status_code, 409)
        self.assertEqual(empty.get_json()["status"], 409)

    def test_simultaneous_calls_get_distinct_tickets(self):
        first = self.make_ticket(name="First Guest").get_json()
        second = self.make_ticket(name="Second Guest").get_json()
        endpoint = f"/api/v1/services/{self.service_id}/call-next"
        barrier = Barrier(3)
        results = []

        def call_next():
            with app.test_client() as client:
                barrier.wait()
                response = client.post(endpoint)
                results.append((response.status_code, response.get_json()["id"]))

        threads = [Thread(target=call_next) for _ in range(2)]
        for thread in threads:
            thread.start()
        barrier.wait()
        for thread in threads:
            thread.join()

        self.assertEqual([status for status, _ in results], [200, 200])
        self.assertEqual({ticket_id for _, ticket_id in results}, {first["id"], second["id"]})

    def test_validation_transitions_and_error_shape(self):
        invalid = self.client.post("/api/v1/tickets", json={"name": ""})
        self.assertEqual(invalid.status_code, 422)
        self.assertEqual(
            set(invalid.get_json()),
            {"title", "status", "errors"},
        )

        ticket = self.make_ticket().get_json()
        served_early = self.client.patch(
            f"/api/v1/tickets/{ticket['id']}",
            json={"status": "served"},
        )
        self.assertEqual(served_early.status_code, 409)

        called = self.client.patch(
            f"/api/v1/tickets/{ticket['id']}",
            json={"status": "called"},
        )
        self.assertEqual(called.status_code, 200)
        served = self.client.patch(
            f"/api/v1/tickets/{ticket['id']}",
            json={"status": "served"},
        )
        self.assertEqual(served.status_code, 200)
        invalid_filter = self.client.get("/api/v1/tickets?status=unknown")
        self.assertEqual(invalid_filter.status_code, 400)
        self.assertEqual(invalid_filter.get_json()["status"], 400)
        missing_route = self.client.get("/api/v1/not-a-resource")
        self.assertEqual(missing_route.status_code, 404)
        self.assertEqual(missing_route.get_json()["status"], 404)
        unsupported_method = self.client.put("/api/v1/services")
        self.assertEqual(unsupported_method.status_code, 405)
        self.assertEqual(unsupported_method.get_json()["status"], 405)

    def test_service_lifecycle_and_delete_protection(self):
        service_name = f"{self.prefix} managed"
        created = self.client.post(
            "/api/v1/services",
            json={"name": service_name, "avg_minutes": 8},
        )
        self.assertEqual(created.status_code, 201)
        service_id = created.get_json()["id"]
        updated = self.client.patch(
            f"/api/v1/services/{service_id}",
            json={"active": False},
        )
        self.assertFalse(updated.get_json()["active"])

        conflict = self.client.delete(f"/api/v1/services/{service_id}")
        self.assertEqual(conflict.status_code, 204)

        response = self.make_ticket()
        self.assertEqual(response.status_code, 201)
        protected = self.client.delete(f"/api/v1/services/{self.service_id}")
        self.assertEqual(protected.status_code, 409)

    def test_staff_queue_ticket_and_report_pages_render(self):
        ticket = self.make_ticket(name="Screen Guest").get_json()

        staff_page = self.client.get("/staff")
        ticket_page = self.client.get(f"/queue/{ticket['id']}")
        report_page = self.client.get("/staff/reports")

        self.assertEqual(staff_page.status_code, 200)
        self.assertIn(b"Screen Guest", staff_page.data)
        self.assertEqual(ticket_page.status_code, 200)
        self.assertIn(b"You're next!", ticket_page.data)
        self.assertEqual(report_page.status_code, 200)
        self.assertIn(b"Recent daily activity", report_page.data)


if __name__ == "__main__":
    unittest.main()
