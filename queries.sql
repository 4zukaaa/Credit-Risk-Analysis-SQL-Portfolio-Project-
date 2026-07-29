-- ============================================================
-- DanaCepat P2P Lending - Credit Risk Analysis
-- Portfolio Project: SQL untuk Data Analyst
-- ============================================================
-- Struktur file: dari basic aggregation -> business insight -> advanced (CTE, window function)
-- Jalankan: sqlite3 danacepat.db < queries.sql
-- atau buka danacepat.db pakai DB Browser for SQLite / VS Code SQLite extension
-- ============================================================


-- [1] BASIC: Berapa total dana disalurkan & rata-rata pinjaman?
-- ------------------------------------------------------------
SELECT
    COUNT(*)                       AS total_pinjaman,
    SUM(loan_amount)               AS total_disbursed,
    ROUND(AVG(loan_amount), 0)     AS rata_rata_pinjaman
FROM loans;


-- [2] BASIC: Distribusi status pinjaman (lunas / terlambat / gagal bayar)
-- ------------------------------------------------------------
SELECT
    status,
    COUNT(*)                                       AS jumlah,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM loans), 2) AS persentase
FROM loans
GROUP BY status
ORDER BY jumlah DESC;


-- [3] BUSINESS INSIGHT: Default rate per occupation
-- Pertanyaan bisnis: segmen pekerjaan mana yang paling berisiko?
-- ------------------------------------------------------------
SELECT
    c.occupation,
    COUNT(l.loan_id)                                                       AS total_pinjaman,
    SUM(CASE WHEN l.status = 'gagal_bayar' THEN 1 ELSE 0 END)              AS jumlah_default,
    ROUND(100.0 * SUM(CASE WHEN l.status = 'gagal_bayar' THEN 1 ELSE 0 END)
          / COUNT(l.loan_id), 2)                                           AS default_rate_persen
FROM loans l
JOIN customers c ON c.customer_id = l.customer_id
GROUP BY c.occupation
ORDER BY default_rate_persen DESC;


-- [4] BUSINESS INSIGHT: Rasio pinjaman terhadap income -> apakah makin besar rasio, makin berisiko?
-- ------------------------------------------------------------
SELECT
    CASE
        WHEN 1.0 * l.loan_amount / c.monthly_income < 0.2 THEN 'A. < 20% income'
        WHEN 1.0 * l.loan_amount / c.monthly_income < 0.5 THEN 'B. 20-50% income'
        WHEN 1.0 * l.loan_amount / c.monthly_income < 1.0 THEN 'C. 50-100% income'
        ELSE 'D. > 100% income'
    END                                                             AS rasio_pinjaman_income,
    COUNT(*)                                                        AS total_pinjaman,
    ROUND(100.0 * SUM(CASE WHEN l.status = 'gagal_bayar' THEN 1 ELSE 0 END)
          / COUNT(*), 2)                                            AS default_rate_persen
FROM loans l
JOIN customers c ON c.customer_id = l.customer_id
GROUP BY rasio_pinjaman_income
ORDER BY rasio_pinjaman_income;


-- [5] COHORT ANALYSIS: Default rate berdasarkan bulan disbursement
-- Pertanyaan bisnis: apakah kualitas pinjaman memburuk/membaik dari waktu ke waktu?
-- ------------------------------------------------------------
SELECT
    strftime('%Y-%m', disbursement_date)                              AS cohort_bulan,
    COUNT(*)                                                          AS total_pinjaman,
    ROUND(100.0 * SUM(CASE WHEN status = 'gagal_bayar' THEN 1 ELSE 0 END)
          / COUNT(*), 2)                                              AS default_rate_persen
FROM loans
GROUP BY cohort_bulan
ORDER BY cohort_bulan;


-- [6] WINDOW FUNCTION: Ranking kota berdasarkan total dana disalurkan
-- + running total (kumulatif) -> menunjukkan penguasaan window function
-- ------------------------------------------------------------
SELECT
    city,
    total_disbursed,
    RANK() OVER (ORDER BY total_disbursed DESC)            AS ranking,
    SUM(total_disbursed) OVER (ORDER BY total_disbursed DESC) AS running_total
FROM (
    SELECT c.city, SUM(l.loan_amount) AS total_disbursed
    FROM loans l
    JOIN customers c ON c.customer_id = l.customer_id
    GROUP BY c.city
);


-- [7] CTE: Nasabah "repeat late payer" -> pernah lunas TAPI juga pernah telat/gagal bayar
-- Ini segmen menarik untuk credit scoring: bukan nasabah baru, tapi polanya tidak stabil
-- ------------------------------------------------------------
WITH loan_summary AS (
    SELECT
        customer_id,
        COUNT(*)                                                     AS total_loans,
        SUM(CASE WHEN status = 'lunas' THEN 1 ELSE 0 END)             AS n_lunas,
        SUM(CASE WHEN status IN ('terlambat','gagal_bayar') THEN 1 ELSE 0 END) AS n_bermasalah
    FROM loans
    GROUP BY customer_id
)
SELECT
    c.full_name,
    c.occupation,
    ls.total_loans,
    ls.n_lunas,
    ls.n_bermasalah
FROM loan_summary ls
JOIN customers c ON c.customer_id = ls.customer_id
WHERE ls.n_lunas > 0 AND ls.n_bermasalah > 0
ORDER BY ls.total_loans DESC
LIMIT 20;


-- [8] ADVANCED: Skor risiko sederhana per nasabah (gabungan beberapa sinyal)
-- Menunjukkan kemampuan translate logika bisnis -> SQL bertingkat (subquery + CASE)
-- ------------------------------------------------------------
WITH customer_loans AS (
    SELECT
        c.customer_id,
        c.full_name,
        c.occupation,
        c.monthly_income,
        COUNT(l.loan_id)                                                          AS total_loans,
        SUM(CASE WHEN l.status = 'gagal_bayar' THEN 1 ELSE 0 END)                  AS n_default,
        AVG(p.days_late)                                                          AS avg_days_late
    FROM customers c
    JOIN loans l ON l.customer_id = c.customer_id
    JOIN payments p ON p.loan_id = l.loan_id
    GROUP BY c.customer_id
)
SELECT
    full_name,
    occupation,
    total_loans,
    n_default,
    ROUND(avg_days_late, 1)                                        AS avg_days_late,
    CASE
        WHEN n_default = 0 AND avg_days_late < 5   THEN 'Low Risk'
        WHEN n_default <= 1 AND avg_days_late < 20 THEN 'Medium Risk'
        ELSE 'High Risk'
    END                                                             AS risk_segment
FROM customer_loans
ORDER BY n_default DESC, avg_days_late DESC
LIMIT 30;


-- [9] BUSINESS INSIGHT: Berapa kerugian riil (loss) dari loan yang gagal bayar?
-- amount_paid pada gagal_bayar mencerminkan pembayaran parsial sebelum macet total
-- ------------------------------------------------------------
SELECT
    l.loan_id,
    c.full_name,
    l.loan_amount,
    p.amount_paid                                          AS terbayar_sebagian,
    (l.loan_amount - p.amount_paid)                         AS estimasi_kerugian
FROM loans l
JOIN customers c ON c.customer_id = l.customer_id
JOIN payments p ON p.loan_id = l.loan_id
WHERE l.status = 'gagal_bayar'
ORDER BY estimasi_kerugian DESC
LIMIT 15;
