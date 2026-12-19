"""Fill a local database with demo technicians, services and a customer.

    python manage.py seed_demo

Local development only: it refuses to run when DEBUG is off. Every demo
account uses DEMO_PASSWORD below. Safe to run again; it updates in place.
"""
from django.conf import settings
from django.core.management.base import BaseCommand, CommandError

from fixitapp.models import Service, User

DEMO_PASSWORD = "FixIT-demo-2026!"

WORKERS = [
    ("Abebe_Plumbing", "Abebe", "Kebede", "0911000001", 9.0108, 38.7613),
    ("Selam_Electric", "Selam", "Tesfaye", "0911000002", 9.0227, 38.7469),
    ("Dawit_Appliances", "Dawit", "Haile", "0911000003", 8.9950, 38.7900),
    ("Meron_Mobile", "Meron", "Alemu", "0911000004", 9.0300, 38.7800),
    ("Yonas_Woodwork", "Yonas", "Girma", "0911000005", 8.9800, 38.7550),
]

SERVICES = [
    ("Abebe_Plumbing", "Kitchen sink & pipe repair", "Leaks, blocked drains and pipe replacement. I bring my own tools and spare fittings.", "Plumbing", 15),
    ("Abebe_Plumbing", "Water heater installation", "Install and service electric water heaters and shower heads, with safe wiring checks.", "Plumbing", 25),
    ("Selam_Electric", "Wiring & socket installation", "New sockets, switches and safe rewiring for homes and small shops.", "Electrical", 28),
    ("Selam_Electric", "Lighting & fan fitting", "Ceiling fans, LED lights and dimmers, installed neatly and safely.", "Electrical", 12),
    ("Dawit_Appliances", "Fridge & freezer repair", "Not cooling, noisy or leaking? Diagnosis and repair of most brands.", "Appliances", 20),
    ("Dawit_Appliances", "Washing machine repair", "Drum, pump and motor problems fixed at your home.", "Appliances", 18),
    ("Meron_Mobile", "Phone screen & battery replacement", "Cracked screens, weak batteries and charging ports for Android and iPhone.", "Phones & laptops", 10),
    ("Meron_Mobile", "Laptop cleanup & repair", "Slow laptops, overheating, keyboard and charging issues.", "Phones & laptops", 22),
    ("Yonas_Woodwork", "Door, hinge & lock repair", "Squeaky or sagging doors, broken hinges and new locks fitted.", "Carpentry", 10),
    ("Yonas_Woodwork", "Custom shelves & cabinets", "Measured, built and installed shelving and kitchen cabinets.", "Carpentry", 45),
]


class Command(BaseCommand):
    help = "Create demo technicians, services and a customer (local development only)."

    def handle(self, *args, **options):
        if not settings.DEBUG:
            raise CommandError("seed_demo only runs with DEBUG=True, so it never touches production data.")

        workers = {}
        for username, first, last, phone, lat, lng in WORKERS:
            workers[username] = self._user(username, "worker", first, last, phone, lat, lng)
        self._user("Hana", "customer", "Hana", "Bekele", "0911000010", 9.005, 38.763)

        for username, title, description, category, price in SERVICES:
            worker = workers[username]
            Service.objects.update_or_create(
                worker=worker,
                title=title,
                defaults={
                    "description": description,
                    "category": category,
                    "price": price,
                    "latitude": worker.latitude,
                    "longitude": worker.longitude,
                },
            )

        self.stdout.write(self.style.SUCCESS(
            f"Demo data ready: {len(WORKERS)} technicians, {len(SERVICES)} services, customer 'Hana'. "
            "Password for every demo account: see DEMO_PASSWORD in this command's file."
        ))

    def _user(self, username, role, first, last, phone, lat, lng):
        user, _ = User.objects.update_or_create(
            username=username,
            defaults={
                "role": role, "first_name": first, "last_name": last,
                "phone_number": phone, "latitude": lat, "longitude": lng,
            },
        )
        user.set_password(DEMO_PASSWORD)
        user.save()
        return user
