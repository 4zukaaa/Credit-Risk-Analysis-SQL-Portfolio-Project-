-- Schema: DanaCepat P2P Lending Dummy DB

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

