"""
Generate dummy dataset: P2P Lending / Fintech Credit Risk
Portfolio project - Data Analyst

Domain: platform pinjaman online (P2P lending) fiktif bernama "DanaCepat"
Tujuan: dataset yang punya pola realistis (income rendah + occupation tertentu
        -> risiko default lebih tinggi) supaya query analisis menghasilkan
        insight yang masuk akal, bukan random noise.
"""

import sqlite3
import random
from datetime import datetime, timedelta
from faker import Faker

fake = Faker("id_ID")
random.seed(42)
Faker.seed(42)

DB_PATH = "danacepat.db"

OCCUPATIONS = [
    "Karyawan Swasta", "Wiraswasta", "Freelancer", "PNS",
    "Buruh Harian", "Driver Ojek Online", "Pedagang", "Guru/Tenaga Pendidik"
]

# risk multiplier per occupation -> dipakai untuk simulasi probabilitas default
OCCUPATION_RISK = {
    "Karyawan Swasta": 0.08,
    "Wiraswasta": 0.15,
    "Freelancer": 0.22,
    "PNS": 0.04,
    "Buruh Harian": 0.28,
    "Driver Ojek Online": 0.20,
    "Pedagang": 0.17,
    "Guru/Tenaga Pendidik": 0.06,
}

CITIES = ["Jakarta", "Bandung", "Surabaya", "Medan", "Yogyakarta",
          "Semarang", "Makassar", "Denpasar", "Palembang", "Malang"]

N_CUSTOMERS = 600
N_LOANS = 950

conn = sqlite3.connect(DB_PATH)
cur = conn.cursor()

cur.executescript("""
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS loans;
DROP TABLE IF EXISTS credit_score_log;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
    customer_id     INTEGER PRIMARY KEY,
    full_name       TEXT NOT NULL,
    age             INTEGER NOT NULL,
    city            TEXT NOT NULL,
    occupation      TEXT NOT NULL,
    monthly_income  INTEGER NOT NULL,
    registration_date TEXT NOT NULL
);

CREATE TABLE loans (
    loan_id         INTEGER PRIMARY KEY,
    customer_id     INTEGER NOT NULL REFERENCES customers(customer_id),
    loan_amount     INTEGER NOT NULL,
    interest_rate   REAL NOT NULL,       -- persen per tenor
    tenor_days      INTEGER NOT NULL,
    disbursement_date TEXT NOT NULL,
    due_date        TEXT NOT NULL,
    status          TEXT NOT NULL        -- 'lunas', 'terlambat', 'gagal_bayar'
);

CREATE TABLE payments (
    payment_id      INTEGER PRIMARY KEY,
    loan_id         INTEGER NOT NULL REFERENCES loans(loan_id),
    payment_date    TEXT,
    amount_paid     INTEGER,
    days_late       INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE credit_score_log (
    log_id          INTEGER PRIMARY KEY,
    customer_id     INTEGER NOT NULL REFERENCES customers(customer_id),
    score           INTEGER NOT NULL,   -- 300-850 style
    score_date      TEXT NOT NULL
);
""")

# ---------- customers ----------
customers = []
for cid in range(1, N_CUSTOMERS + 1):
    occ = random.choice(OCCUPATIONS)
    age = random.randint(21, 55)
    base_income = {
        "PNS": 6_000_000, "Karyawan Swasta": 7_000_000, "Guru/Tenaga Pendidik": 4_500_000,
        "Wiraswasta": 8_000_000, "Freelancer": 4_000_000, "Pedagang": 3_500_000,
        "Buruh Harian": 2_800_000, "Driver Ojek Online": 3_200_000,
    }[occ]
    income = int(base_income * random.uniform(0.6, 1.8))
    reg_date = fake.date_between(start_date="-2y", end_date="-30d")
    customers.append((cid, fake.name(), age, random.choice(CITIES), occ, income, reg_date.isoformat()))

cur.executemany("INSERT INTO customers VALUES (?,?,?,?,?,?,?)", customers)

# ---------- loans + payments ----------
loans = []
payments = []
score_logs = []
payment_id = 1

for lid in range(1, N_LOANS + 1):
    cust = random.choice(customers)
    cid, _, age, city, occ, income, reg_date = cust

    loan_amount = random.choice([500_000, 1_000_000, 1_500_000, 2_000_000, 3_000_000, 5_000_000, 10_000_000])
    interest_rate = round(random.uniform(1.5, 4.0), 2)  # per tenor, gaya pinjol
    tenor_days = random.choice([7, 14, 30, 60, 90])

    reg_dt = datetime.fromisoformat(reg_date)
    disb_date = reg_dt + timedelta(days=random.randint(1, 500))
    if disb_date > datetime(2026, 7, 29):
        disb_date = datetime(2026, 7, 29) - timedelta(days=random.randint(5, 200))
    due_date = disb_date + timedelta(days=tenor_days)

    # probabilitas default dipengaruhi occupation risk + rasio pinjaman/income
    risk_base = OCCUPATION_RISK[occ]
    loan_to_income_ratio = loan_amount / max(income, 1)
    risk_adjusted = min(risk_base + loan_to_income_ratio * 0.05, 0.75)

    roll = random.random()
    if roll < risk_adjusted:
        status = "gagal_bayar"
        days_late = random.randint(31, 120)
        pay_date = None
        amount_paid = int(loan_amount * random.uniform(0, 0.4))  # sebagian bisa kebayar sebagian
    elif roll < risk_adjusted + 0.20:
        status = "terlambat"
        days_late = random.randint(1, 30)
        pay_date = (due_date + timedelta(days=days_late)).date().isoformat()
        amount_paid = int(loan_amount * (1 + interest_rate / 100))
    else:
        status = "lunas"
        days_late = 0
        pay_date = (due_date - timedelta(days=random.randint(0, 3))).date().isoformat()
        amount_paid = int(loan_amount * (1 + interest_rate / 100))

    loans.append((lid, cid, loan_amount, interest_rate, tenor_days,
                   disb_date.date().isoformat(), due_date.date().isoformat(), status))

    payments.append((payment_id, lid, pay_date, amount_paid, days_late))
    payment_id += 1

    # simulasi credit score log (1-2 entry per customer, dipengaruhi status loan)
    score_base = 750 - int(risk_base * 500)
    if status == "gagal_bayar":
        score_base -= random.randint(80, 150)
    elif status == "terlambat":
        score_base -= random.randint(20, 50)
    score_base = max(300, min(850, score_base))
    score_logs.append((len(score_logs) + 1, cid, score_base, due_date.date().isoformat()))

cur.executemany("INSERT INTO loans VALUES (?,?,?,?,?,?,?,?)", loans)
cur.executemany("INSERT INTO payments VALUES (?,?,?,?,?)", payments)
cur.executemany("INSERT INTO credit_score_log VALUES (?,?,?,?)", score_logs)

conn.commit()

# quick sanity check
print("customers:", cur.execute("SELECT COUNT(*) FROM customers").fetchone()[0])
print("loans:", cur.execute("SELECT COUNT(*) FROM loans").fetchone()[0])
print("status breakdown:")
for row in cur.execute("SELECT status, COUNT(*) FROM loans GROUP BY status"):
    print(" ", row)

conn.close()
print("\nDone -> danacepat.db")
