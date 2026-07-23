# Use Case — APEI Enrollment Marketing (Acquisition Efficiency + Governance)

A custom AtScale conversational-BI / semantic-layer demo for **American Public Education,
Inc. (APEI)**, focused on their stated first use case — **marketing** — and built to
resonate with a governance-minded buyer via **user-based row-level security**.

36 months of deterministic synthetic enrollment-marketing data (2023-07-01 → 2026-06-30),
unified across APEI's two divisions: **Military+** (American Military University / American
Public University) and **Health+** (Rasmussen University / Hondros College of Nursing).

## 1. Business context

APEI educates those "in service to others" — active-duty military, veterans, military
families, and nurses/health professionals — across two divisions with very different
marketing motions. Their June-2026 investor materials call out **"Marketing Acceleration"**
as an explicit use of $300–400M of incremental cash through 2029, so *where marketing
dollars work hardest* is directly on-strategy.

The demo answers acquisition-efficiency questions an agent gets asked constantly —
*"what's our cost per start by channel?"*, *"why did Military+ cost per start spike in
Q4 2025?"* — with **one governed definition** of every metric, enforced identically across
every BI tool. And because the buyer has a strong governance background, the same
`cost per start` question returns **only the divisions a user is entitled to see**:
a Health+ analyst never sees Military+ data, enforced once at the semantic layer.

## 2. Star schema & grain

9 dimensions + 3 facts. `division_id` (1 = Military+, 2 = Health+) sits directly on every
fact as the RLS anchor (integer key — no CHAR-padding pitfalls). Cost-per-X is computed
across two conformed-dimension facts: **fact_marketing_spend** (cost, as if from ad
platforms) and **fact_funnel** (leads/applications/starts, as if from the CRM/SIS).

| Table | Grain | Key measures |
|---|---|---|
| `fact_marketing_spend` | one row per (date × campaign × geography × program) | spend, impressions, clicks |
| `fact_funnel` | one row per (date × campaign × geography × program × audience) acquisition cohort | leads, applications, enrollments (**starts**), expected_first_year_revenue |
| `fact_marketing_budget` | one row per (month × division × channel) | target_spend |

`division_id`, `institution_id`, `audience_id`, `channel_id` are carried (denormalized) on
the facts so every drill and the RLS filter are a single hop.

**Attribution model:** the funnel is a **last-touch acquisition-cohort** fact — leads,
applications, and eventual starts are attributed to the acquiring channel/campaign and to
the **inquiry (acquisition) date**. So "starts in Q4 2025" means "starts from leads acquired
in Q4 2025," which aligns starts to the spend that generated them (clean cost-per-start).

## 3. Personas & sample questions

**VP / CMO Enrollment Marketing** — channel mix, division efficiency, pacing vs plan.
- *"What's our blended cost per start, and how does it split Military+ vs Health+?"*
- *"How much of our enrollment comes from paid media vs earned/owned channels?"*
- *"Are we pacing to marketing budget by division this month?"*

**Divisional Marketing Director** — campaign/program/geography performance.
- *"Which campaigns deliver active-duty starts most cheaply?"*
- *"Which Health+ campuses convert applications to starts best?"*
- *"Is the BSN / MSN ladder growing faster than diploma programs?"*

**Marketing Analyst / Governance (Hans)** — funnel yield, restricted to Health+.
- *"Inquiry → application → start conversion by audience — where's the drop-off?"*
- *"Cost per start excluding brand campaigns?"*
- *(sees Health+ only — Military+ rows are invisible to this user)*

## 4. Governed metrics (for the semantic layer)

| Metric | Definition |
|---|---|
| **Cost per Lead (CPL)** | SUM(spend) / SUM(leads) |
| **Cost per Application** | SUM(spend) / SUM(applications) |
| **Cost per Start (CPS / CPA)** | SUM(spend) / SUM(enrollments) — the headline acquisition-efficiency metric |
| **Lead→App / App→Start / Lead→Start rates** | ratios of the additive funnel counts |
| **Marketing spend, impressions, clicks** | additive base measures |
| **CTR** | clicks / impressions (paid-digital channels) |
| **Expected first-year revenue** | SUM(expected_first_year_revenue) — starts × program first-year tuition |
| **Budget attainment** | actual spend / target_spend |

## 5. Dimensions & hierarchies

- **Date** (1,096 days): day → ISO week → month → quarter → year; plus `quarter_label`
  ("2025-Q4") in APEI's reporting vernacular, `season`, holiday flags.
- **Division**: Military+ / Health+ — the primary drill and the RLS anchor.
- **Audience** (sub-segment): Active-Duty, Reserve/Guard, Veteran, Military Family
  (Military+); Prospective Nurse–Campus, Prospective Nurse–Online, Allied Health,
  Working Adult (Health+); + brand/general per division. Rolls up to `audience_group`.
- **Program** (20): Military+ degrees + Health+ nursing ladder; `credential_level`
  (Certificate → Diploma → Associate → Bachelor → Master) enables the "Leverage the Ladder" drill.
- **Institution / brand** (4): AMU, APU, Rasmussen, Hondros.
- **Channel** (11): Paid Search/Social/Display/CTV, Lead Marketplace, Email, Organic,
  Direct, **Referral**, **Military Base Outreach**, Corp/Gov Partnerships; `channel_family`
  and `is_paid_media` group paid vs earned/owned/field.
- **Campaign** (69): channel × division × audience × program focus; `campaign_type`,
  `is_branded`.
- **Geography** (41): the 27 real Health+ campuses across 8 states (IL, MN, ND, KS, FL, OH,
  IN, MI) → region rollups; "Online — National" + 12 military base regions.

## 6. Row-level security (user-based)

`dim_user_security` maps each user to the division(s) they may see. The semantic-layer
row-security object joins `fact.division_id = dim_user_security.division_id` filtered by
the current user's email:

| User | Divisions visible | Access |
|---|---|---|
| scott.little@atscale.com | Military+, Health+ | Full |
| albert.zhou@atscale.com | Military+, Health+ | Full |
| daniel.gray@atscale.com | Military+, Health+ | Full |
| **hans@atscale.com** | **Health+ only** | Restricted |

Demo beat: run "cost per start by division" as a full-access user (both divisions), then as
Hans (Health+ only) — same governed metric, automatically scoped.

## 7. Engineered narratives (validated at seed 42)

1. **Referral is the most efficient channel; paid video/display the least** (last-touch).
   Cost per start: Referral **$187** · Direct $318 · Organic $365 · Email $590 · Base
   Outreach $610 · Partnerships $708 · Paid Search $997 · Paid Social $1,730 · Lead
   Marketplace $1,884 · Display $5,429 · **Online Video/CTV $9,125**. This mirrors APEI's
   real "40% active-duty referral rate lowers acquisition cost."
2. **Military+ acquires more cheaply than Health+**: **$533** vs **$899** cost per start
   (nursing is seat-limited and competitive in local markets).
3. **The 43-day federal government shutdown (Oct–Nov 2025)** depresses Military+ Active-Duty
   demand: quarterly Active-Duty starts 6,544 (Q3'25) → **4,341 (Q4'25)**, with cost per
   start spiking **$439 → $669**; then a **Q1'26 rebound to 7,609** at $377. Health+ is
   untouched, isolating the story. *(The marquee "why did cost per start spike?" NLQ.)*
4. **Veterans & Families grow faster than Active-Duty**, and **Health+ Bachelor/Master
   nursing (BSN, RN-to-BSN, MSN) grow faster than Diploma/Associate** — the "Leverage the
   Ladder" story. Full-year (2024→2025) Health+ Bachelor starts +23%, Master +25% vs
   Associate +10%.
5. **Branded search is cheaper** ($557) than non-branded ($687); **term-intake seasonality**
   for Health+ campuses vs flatter monthly Military+ starts; distinct per-channel efficiency
   baselines; a gentle **+15% "marketing acceleration"** spend ramp across the window.

## 8. Aggregate shape (seed 42)

- Marketing spend **$168.0M** · leads **1,503,466** · applications **545,191** · starts **245,991**
- Blended: cost/lead **$112** · cost/application **$308** · **cost/start $683**
- Funnel: lead→app **36.3%** · app→start **45.1%** · lead→start **16.4%**
- Division split: Military+ $77.3M / 145,095 starts · Health+ $90.7M / 100,896 starts

## 9. Known limitations

- **Last-touch, acquisition-cohort attribution only.** No multi-touch / touchpoint fact
  (the demo's chosen lens is acquisition efficiency, not attribution). First-touch and
  path analysis are out of scope.
- **No funnel-lag modeling.** Eventual starts are attributed to the acquisition cohort with
  no maturation delay; recent cohorts are not discounted for "still in the funnel."
- **Partial calendar years.** The window is Jul-2023 → Jun-2026, so calendar 2023 (H2 only)
  and 2026 (H1 only) are partial. Point YoY comparisons at full years 2024 & 2025, or use
  trailing-12.
- **CTV/Display look expensive under last-touch** (~$5.4K–$9.1K/start). This is honest to how
  upper-funnel brand/video behaves under last-touch attribution — a feature, not a bug.
- **Expected first-year revenue** is a modeled tuition estimate (starts × program first-year
  tuition), not booked revenue; it is context, not the analytical spine.
- **Single currency (USD).** No FX.
- **Synthetic, deterministic (seed 42).** Names/volumes are representative, not APEI's actual
  figures.
