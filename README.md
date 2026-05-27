# Tech-layoffs-sql-analysis
# 🧹 Tech Layoffs Data Cleaning & Analysis — Microsoft SQL Server
## 📌 Project Overview

This project demonstrates a **full end-to-end data cleaning and exploratory analysis pipeline** using Microsoft SQL Server on a real-world tech industry layoffs dataset. The raw dataset contained 2,361 records of company layoffs spanning from **March 2020 to March 2023**, covering companies across 60 countries and 32 industries.

The goal was to transform a messy, unreliable dataset into a clean, analysis-ready table — then extract meaningful business insights that tell the story of one of the biggest workforce disruptions in tech history.

---

## 📂 Dataset

| Property | Detail |
|---|---|
| **Source** | Tech Layoffs Dataset (2020–2023) |
| **Raw Records** | 2,361 rows |
| **Columns** | 9 (company, location, industry, total_laid_off, percentage_laid_off, date, stage, country, funds_raised_millions) |
| **Import Method** | All columns imported as `NVARCHAR` to prevent import errors |
| **Final Clean Records** | 1,995 rows |

---

## 🛠️ Tools Used

- **Microsoft SQL Server Express** — database engine
- **SQL Server Management Studio (SSMS)** — query editor
- **T-SQL** — data cleaning and analysis language

---

## 🧹 Data Cleaning Process

### Step 1 — Created a Staging Table
Worked on a copy of the raw data to preserve the original at all times. This is best practice in any production data environment.

```sql
SELECT * INTO layoffs_staging FROM layoffs_raw;
```

---

### Step 2 — Removed Duplicate Rows
Used an `IDENTITY` column approach to tag every row with a unique ID, then deleted all rows that were exact duplicates — keeping only the first occurrence.

```sql
ALTER TABLE layoffs_staging ADD row_id INT IDENTITY(1,1);

SELECT MIN(row_id) AS keep_id
INTO #rows_to_keep
FROM layoffs_staging
GROUP BY company, location, industry, total_laid_off,
         percentage_laid_off, date, stage, country, funds_raised_millions;

DELETE FROM layoffs_staging
WHERE row_id NOT IN (SELECT keep_id FROM #rows_to_keep);

ALTER TABLE layoffs_staging DROP COLUMN row_id;
```

**Result:** Removed **5 exact duplicate records** (Yahoo, Cazoo, Casper, Wildlife Studios, Hibob appeared twice).

---

### Step 3 — Fixed Data Types (NVARCHAR → Correct Types)
Since all columns were imported as `NVARCHAR`, every numeric and date column needed to be converted. Used `TRY_CONVERT` instead of `CONVERT` to handle bad values gracefully without crashing the query.

```sql
ALTER TABLE layoffs_staging
ADD layoff_date               DATE,
    total_laid_off_clean      INT,
    percentage_laid_off_clean FLOAT,
    funds_raised_clean        FLOAT;

UPDATE layoffs_staging
SET layoff_date               = TRY_CONVERT(DATE,  [date], 101),
    total_laid_off_clean      = TRY_CONVERT(INT,   total_laid_off),
    percentage_laid_off_clean = TRY_CONVERT(FLOAT, percentage_laid_off),
    funds_raised_clean        = TRY_CONVERT(FLOAT, funds_raised_millions);

ALTER TABLE layoffs_staging
DROP COLUMN [date], total_laid_off, percentage_laid_off, funds_raised_millions;
```

| Column | From | To |
|---|---|---|
| date | NVARCHAR | DATE |
| total_laid_off | NVARCHAR | INT |
| percentage_laid_off | NVARCHAR | FLOAT |
| funds_raised_millions | NVARCHAR | FLOAT |

---

### Step 4 — Filled NULL Industry Values (Self Join)
Four companies had NULL industry values. Used a self-join to borrow the industry from other rows of the same company where the value existed.

```sql
UPDATE t1
SET t1.industry = t2.industry
FROM layoffs_staging t1
JOIN layoffs_staging t2
    ON t1.company = t2.company
WHERE t1.industry IS NULL
  AND t2.industry IS NOT NULL;
```

**Result:** Successfully filled NULL industry for **Airbnb (Travel), Carvana (Transportation), Juul (Consumer), Bally's Interactive (Other)**.

---

### Step 5 — Standardized Text Columns

Three inconsistencies found and corrected:

```sql
-- 1. Standardize Crypto variations
UPDATE layoffs_staging
SET industry = 'Crypto'
WHERE industry IN ('Crypto Currency', 'CryptoCurrency');

-- 2. Remove trailing period from United States
UPDATE layoffs_staging
SET country = REPLACE(country, '.', '')
WHERE country LIKE 'United States%';

-- 3. Convert 'Unknown' stage to NULL
ALTER TABLE layoffs_staging ALTER COLUMN stage NVARCHAR(255) NULL;
UPDATE layoffs_staging SET stage = NULL WHERE stage = 'Unknown';
```

| Issue | Before | After |
|---|---|---|
| Inconsistent industry | Crypto, Crypto Currency, CryptoCurrency | Crypto |
| Trailing punctuation | United States. | United States |
| Misleading stage value | Unknown | NULL |

---

### Step 6 — Removed Rows With No Usable Layoff Data
Rows where BOTH `total_laid_off` AND `percentage_laid_off` were NULL provide zero analytical value and were removed.

```sql
DELETE FROM layoffs_staging
WHERE total_laid_off_clean IS NULL
AND percentage_laid_off_clean IS NULL;
```

**Result:** Removed **361 empty records.**

---

### ✅ Final Data Quality Summary

| Column | NULLs Remaining | Decision |
|---|---|---|
| company | 0 | ✅ Clean |
| industry | 0 | ✅ Clean |
| country | 0 | ✅ Clean |
| layoff_date | 1 | ✅ Genuinely missing — kept |
| stage | 392 | ✅ Legitimate unknowns — kept |
| total_laid_off_clean | 739 | ✅ Cannot be guessed — kept |
| funds_raised_clean | 209 | ✅ Cannot be guessed — kept |

> **Data Cleaning Rule Applied:** Numeric NULLs were never filled with averages or zeros. A NULL honestly means "unknown" — fabricating values corrupts analysis.

---

## 📊 Exploratory Data Analysis & Insights

---

### 1️⃣ Overall Dataset Summary

| Metric | Value |
|---|---|
| Total Companies | 1,995 |
| Total People Laid Off | **383,659** |
| Highest Single Layoff Event | 12,000 (Google/Amazon) |
| Lowest Single Layoff Event | 3 |
| Average Layoff Per Company | 237 |
| Date Range | March 2020 — March 2023 |

> **Insight:** In just 3 years, nearly **384,000 tech workers** lost their jobs — a workforce disruption on a scale not seen since the dot-com crash. The average company cut 237 people, but the distribution is extremely skewed by mega-layoffs from the largest tech firms.

---

### 2️⃣ Top 10 Companies by Total Layoffs

| Rank | Company | Total Laid Off | Max % Cut |
|---|---|---|---|
| 1 | **Amazon** | 18,150 | 3% |
| 2 | Google | 12,000 | 6% |
| 3 | Meta | 11,000 | 13% |
| 4 | Salesforce | 10,090 | 10% |
| 5 | Microsoft | 10,000 | 5% |
| 6 | Philips | 10,000 | 13% |
| 7 | Ericsson | 8,500 | 8% |
| 8 | Uber | 7,585 | 25% |
| 9 | Dell | 6,650 | 5% |
| 10 | Booking.com | 4,601 | 25% |

> **Insight:** The top 10 companies alone account for over **98,000 layoffs** — roughly **26% of all recorded job losses** in the dataset. Notably, Amazon, Google, Microsoft and Meta — the four biggest names in tech — all appear in the top 5. These companies had aggressively over-hired during the pandemic boom and faced intense investor pressure to cut costs as interest rates rose.

---

### 3️⃣ Companies That Laid Off 100% of Staff

Notable well-funded companies that completely shut down:

| Company | Industry | Country | Funds Raised | Date |
|---|---|---|---|---|
| Britishvolt | Transportation | UK | $2.4B | Jan 2023 |
| Quibi | Media | USA | $1.8B | Oct 2020 |
| Katerra | Construction | USA | $1.6B | Jun 2021 |
| BlockFi | Crypto | USA | $1.0B | Nov 2022 |
| Deliveroo Australia | Food | Australia | $1.7B | Nov 2022 |

> **Insight:** This is one of the most striking findings in the dataset. Companies that raised **over $1 billion in venture funding still went completely under**. Quibi raised $1.8B and shut down after just 6 months. Britishvolt raised $2.4B building EV batteries and collapsed in 2023. High funding does not equal survival — business model viability and burn rate management matter far more.

---

### 4️⃣ Layoffs by Industry

| Rank | Industry | Total Laid Off | Companies |
|---|---|---|---|
| 1 | **Consumer** | 45,182 | 86 |
| 2 | Retail | 43,613 | 132 |
| 3 | Other | 36,289 | 79 |
| 4 | Transportation | 33,748 | 109 |
| 5 | Finance | 28,344 | 200 |
| 6 | Healthcare | 25,953 | 120 |
| 7 | Food | 22,855 | 94 |
| 8 | Real Estate | 17,565 | 76 |
| 9 | Travel | 17,159 | 48 |
| 10 | Hardware | 13,828 | 10 |

> **Insight:** Consumer and Retail sectors were devastated — together accounting for nearly **89,000 layoffs**. These sectors over-expanded during the pandemic e-commerce boom and faced brutal corrections when consumer spending normalized. Hardware is particularly notable: only 10 companies but an average of **1,383 layoffs each** — the highest average of any industry — reflecting the scale of companies like Philips and Intel.

---

### 5️⃣ Layoffs by Country

| Rank | Country | Total Laid Off | Companies |
|---|---|---|---|
| 1 | **United States** | 256,559 | 1,027 |
| 2 | India | 35,993 | 126 |
| 3 | Netherlands | 17,220 | 9 |
| 4 | Sweden | 11,264 | 16 |
| 5 | Brazil | 10,391 | 66 |
| 6 | Germany | 8,701 | 55 |
| 7 | United Kingdom | 6,398 | 46 |
| 8 | Canada | 6,319 | 81 |
| 9 | Singapore | 5,995 | 22 |
| 10 | China | 5,905 | 9 |

> **Insight:** The United States accounts for a staggering **66.8% of all recorded layoffs** despite representing only 51% of companies in the dataset — confirming that US-based tech firms executed far larger cuts on average. The Netherlands is a surprising third place, driven by massive Philips layoffs. India's high number reflects the large tech outsourcing workforce that was contracted and released at scale.

---

### 6️⃣ Layoffs by Year

| Year | Total Laid Off | Layoff Events | Biggest Single Event |
|---|---|---|---|
| 2020 | 80,998 | 475 | 4,375 |
| 2021 | 15,823 | 31 | 2,434 |
| 2022 | 160,661 | 811 | 11,000 |
| 2023 | 125,677 | 299 | 12,000 |

> **Insight:** The data tells a clear three-chapter story:
> - **2020** — Pandemic shock. Companies cut immediately as revenue collapsed (80K layoffs across 475 events).
> - **2021** — Recovery and rehiring. Only 31 recorded events — the lowest by far — as stimulus money and zero interest rates fuelled a massive hiring boom.
> - **2022** — The reckoning. Interest rates rose, valuations crashed, and companies that over-hired paid the price. **160,661 layoffs** — the worst year by far with 811 separate events.
> - **2023** — Continuation. Already at 125K layoffs by March alone, 2023 was on track to rival or exceed 2022.

---

### 7️⃣ Monthly Layoff Trend

The data begins in **March 2020** with 9,628 layoffs and spikes to **26,710 in April 2020** — the immediate pandemic shock. Layoffs then gradually declined through 2021 before exploding again in late 2022 and early 2023.

> **Key months to note:**
> - **April 2020** — 26,710 (pandemic panic peak)
> - **May 2020** — 25,804 (second wave of cuts)
> - **Late 2022** — sustained high monthly totals as rate hikes bite
> - **Early 2023** — new peaks as big tech announces mega-layoffs

---

### 8️⃣ Rolling Total of Layoffs Over Time

The cumulative layoff counter crossed:
- **80,000** by end of 2020
- **95,000** by end of 2021 (slowest growth year)
- **255,000** by end of 2022 (fastest growth year)
- **383,659** total by March 2023

> **Insight:** The rolling total visualizes the compounding nature of the crisis. The near-flat line through 2021 followed by the steep acceleration from late 2022 is the clearest visual representation of how quickly the tech hiring bust reversed the boom.

---

### 9️⃣ Top 5 Companies Per Year (DENSE_RANK)

| Year | Rank | Company | Laid Off |
|---|---|---|---|
| 2020 | 1 | **Uber** | 7,525 |
| 2020 | 2 | Booking.com | 4,375 |
| 2020 | 3 | Groupon | 2,800 |
| 2020 | 4 | Swiggy | 2,250 |
| 2020 | 5 | Airbnb | 1,900 |
| 2021 | 1 | **Bytedance** | 3,600 |
| 2021 | 2 | Katerra | 2,434 |

> **Insight:** 2020 was dominated by **travel and gig economy** companies — Uber, Booking.com and Airbnb were all catastrophically hit as global travel stopped overnight. By 2022–2023, the leaders shifted entirely to **big tech** — Meta, Amazon, Google — showing how the crisis evolved from a sector-specific shock into a broad tech industry reckoning.

---

### 🔟 Layoffs by Company Stage

| Stage | Companies | Total Laid Off | Avg Per Company |
|---|---|---|---|
| **Post-IPO** | 308 | 204,132 | 663 |
| Acquired | 115 | 27,576 | 240 |
| Series C | 202 | 20,017 | 99 |
| Series D | 168 | 19,225 | 114 |
| Series B | 209 | 15,311 | 73 |
| Series E | 92 | 12,697 | 138 |
| Private Equity | 26 | 7,957 | 306 |

> **Insight:** **Post-IPO companies are responsible for 53% of all layoffs** despite being just 15% of companies — and their average cut of 663 per event is nearly 3x the next highest group. Public companies face direct investor scrutiny on headcount costs in a way private startups do not. When interest rates rose and growth multiples compressed, public tech companies had no choice but to act fast and cut deep to protect their stock price.

---

## 🔑 Key Takeaways

1. **The 2021 calm was the anomaly** — zero interest rates and stimulus money created a false hiring boom that the entire industry paid for in 2022–2023.

2. **Funding raised does not guarantee survival** — multiple companies with $1B+ in funding still laid off 100% of staff and shut down entirely.

3. **Post-IPO companies drove the crisis** — public market pressure meant listed companies cut faster and deeper than private startups at similar stages.

4. **The US bears 67% of all layoffs** — reflecting both where tech is concentrated and the aggressive cost-cutting culture of US public companies vs. their global counterparts.

5. **Consumer and Retail were hardest hit by industry** — pandemic-era e-commerce expansion proved unsustainable when physical retail and normal spending patterns returned.

6. **Hardware companies cut the deepest on average** — 1,383 per company on average, nearly 3x the Consumer sector average, driven by large established companies like Philips restructuring entire divisions.

---

## 📁 Project Structure

```
layoffs-sql-cleaning/
│
├── README.md                  ← This file
├── 01_create_staging.sql      ← Create working copy
├── 02_remove_duplicates.sql   ← Duplicate removal
├── 03_fix_data_types.sql      ← Type conversions
├── 04_fill_nulls.sql          ← Self-join industry fill
├── 05_standardize_text.sql    ← Text normalization
├── 06_remove_empty_rows.sql   ← Remove unusable rows
└── 07_eda_queries.sql         ← All 10 analysis queries
```

---

## 💡 Skills Demonstrated

- ✅ Staging table best practices
- ✅ Duplicate detection and removal using `IDENTITY` + CTE
- ✅ Safe type conversion with `TRY_CONVERT`
- ✅ NULL handling strategy — filling vs. preserving
- ✅ Self-joins for data enrichment
- ✅ Text standardization and data normalization
- ✅ Aggregate analysis with `GROUP BY`
- ✅ Window functions — `SUM() OVER`, `DENSE_RANK() OVER`
- ✅ Common Table Expressions (CTEs)
- ✅ Rolling totals and time-series analysis
- ✅ Multi-year ranking with `PARTITION BY`

---

*Data covers March 2020 – March 2023 | Analysis performed in Microsoft SQL Server Express using T-SQL*
