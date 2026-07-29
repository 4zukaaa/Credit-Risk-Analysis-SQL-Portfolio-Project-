# DanaCepat — Credit Risk Analysis (SQL Portfolio Project)

## Konteks Bisnis (Case Study)
DanaCepat adalah platform P2P lending fiktif. Tim risk & finance ingin tahu:
**segmen nasabah mana yang paling berisiko gagal bayar, dan bagaimana pola itu
berubah dari waktu ke waktu** — supaya kebijakan approval pinjaman & bunga bisa
disesuaikan per segmen, bukan pukul rata.

Dataset dibuat sintetis (600 nasabah, 950 pinjaman) dengan pola risiko yang
sengaja dikorelasikan ke pekerjaan & rasio pinjaman/income, supaya query
menghasilkan insight yang realistis untuk dipresentasikan.

## Struktur File
```
sql_project/
├── generate_data.py   # generator dataset (Faker + SQLite), reproducible (seed=42)
├── danacepat.db        # database SQLite hasil generate
├── schema.sql          # DDL 4 tabel: customers, loans, payments, credit_score_log
├── queries.sql          # 9 query: basic -> business insight -> window function -> CTE
└── README.md
```

## Entity Relationship (ringkas)
```
customers (1) ──< loans (1) ──< payments
customers (1) ──< credit_score_log
```

## Key Findings (dari queries.sql)
1. **Default rate tertinggi**: Buruh Harian (26.7%) dan Freelancer (23.9%) —
   ~4-5x lebih tinggi dibanding PNS (6.1%) dan Guru (5.9%).
2. **Rasio pinjaman/income** berkorelasi positif dengan default rate — nasabah
   yang meminjam >100% dari income bulanan punya risiko jauh lebih tinggi.
3. Ditemukan segmen **"repeat late payer"** — nasabah yang pernah lunas TAPI
   juga pernah bermasalah. Ini kandidat kuat untuk credit scoring dinamis,
   bukan sekadar blacklist/whitelist statis.

## Skill yang Ditunjukkan
- **Data modeling**: desain skema relasional dari kebutuhan bisnis
- **Aggregation & GROUP BY**: distribusi status, default rate per segmen
- **CASE WHEN untuk binning**: segmentasi rasio pinjaman/income
- **Window functions**: RANK(), running total (SUM() OVER)
- **CTE (WITH)**: query bertingkat untuk logika bisnis kompleks (risk scoring)
- **Business framing**: setiap query dimulai dari pertanyaan bisnis, bukan
  sekadar "tampilkan data"

## Cara Menjalankan
```bash
python3 generate_data.py        # regenerate dataset jika perlu (reproducible, seed=42)
sqlite3 danacepat.db < queries.sql   # jalankan semua query
# atau buka danacepat.db dengan DB Browser for SQLite / DBeaver / VS Code extension
```

## Cara Pakai untuk Portofolio
1. **GitHub**: upload folder ini as-is, README ini jadi landing page repo.
2. **Resume bullet point** (contoh):
   > "Built end-to-end SQL credit risk analysis project on synthetic P2P
   > lending data (950 loans); identified occupation & loan-to-income ratio
   > as key default risk drivers using window functions and CTEs."
3. **Interview talking point**: siap jelaskan KENAPA pilih skema ini
   (4 tabel normalized, bukan 1 tabel flat), dan trade-off antara
   pakai CASE WHEN manual vs training model ML untuk risk scoring beneran.
4. **Next step (kalau mau lebih kuat)**: sambungkan ke Python (pandas) untuk
   visualisasi, atau ke Tableau/Power BI untuk dashboard — ini natural bridge
   ke project berikutnya di portofolio kamu.
