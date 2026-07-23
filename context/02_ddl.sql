-- 02_ddl.sql — apei_enrollment_marketing schema
-- 12 tables: 9 dimensions + 3 facts. Idempotent via CREATE OR REPLACE.
-- Canonical DDL (the downstream AtScale/SML model consumes this file).

USE DATABASE <% database %>;
USE SCHEMA <% schema %>;

-- ============================================================
-- Dimensions
-- ============================================================

CREATE OR REPLACE TABLE dim_date (
    date_id        DATE        NOT NULL PRIMARY KEY,
    day_of_week    NUMBER(1,0) NOT NULL,
    day_name       VARCHAR(10) NOT NULL,
    day_of_month   NUMBER(2,0) NOT NULL,
    day_of_year    NUMBER(3,0) NOT NULL,
    iso_week       NUMBER(2,0) NOT NULL,
    iso_year       NUMBER(4,0) NOT NULL,
    month_num      NUMBER(2,0) NOT NULL,
    month_name     VARCHAR(10) NOT NULL,
    year_month     VARCHAR(7)  NOT NULL,
    quarter_num    NUMBER(1,0) NOT NULL,
    quarter_name   VARCHAR(2)  NOT NULL,
    quarter_label  VARCHAR(10) NOT NULL,
    year_num       NUMBER(4,0) NOT NULL,
    season         VARCHAR(10) NOT NULL,
    is_weekend     BOOLEAN     NOT NULL,
    is_month_start BOOLEAN     NOT NULL,
    is_holiday     BOOLEAN     NOT NULL,
    holiday_name   VARCHAR(40)
);

CREATE OR REPLACE TABLE dim_division (
    division_id        NUMBER(10,0) NOT NULL PRIMARY KEY,
    division_name      VARCHAR(30)  NOT NULL,
    division_code      VARCHAR(10)  NOT NULL,
    division_full_name VARCHAR(120) NOT NULL
);

CREATE OR REPLACE TABLE dim_audience (
    audience_id    NUMBER(10,0) NOT NULL PRIMARY KEY,
    audience_name  VARCHAR(50)  NOT NULL,
    audience_group VARCHAR(40)  NOT NULL,
    division_id    NUMBER(10,0) NOT NULL REFERENCES dim_division(division_id)
);

CREATE OR REPLACE TABLE dim_program (
    program_id         NUMBER(10,0) NOT NULL PRIMARY KEY,
    program_name       VARCHAR(60)  NOT NULL,
    program_group      VARCHAR(40)  NOT NULL,
    credential_level   VARCHAR(20)  NOT NULL,
    division_id        NUMBER(10,0) NOT NULL REFERENCES dim_division(division_id),
    is_online          BOOLEAN      NOT NULL,
    first_year_tuition NUMBER(10,0) NOT NULL
);

CREATE OR REPLACE TABLE dim_institution (
    institution_id    NUMBER(10,0) NOT NULL PRIMARY KEY,
    institution_name  VARCHAR(60)  NOT NULL,
    institution_short VARCHAR(10)  NOT NULL,
    division_id       NUMBER(10,0) NOT NULL REFERENCES dim_division(division_id),
    delivery_mode     VARCHAR(20)  NOT NULL
);

CREATE OR REPLACE TABLE dim_channel (
    channel_id     NUMBER(10,0) NOT NULL PRIMARY KEY,
    channel_name   VARCHAR(40)  NOT NULL,
    channel_type   VARCHAR(20)  NOT NULL,
    channel_family VARCHAR(20)  NOT NULL,
    is_paid_media  BOOLEAN      NOT NULL
);

CREATE OR REPLACE TABLE dim_geography (
    geo_id      NUMBER(10,0) NOT NULL PRIMARY KEY,
    geo_name    VARCHAR(50)  NOT NULL,
    geo_type    VARCHAR(20)  NOT NULL,
    city        VARCHAR(40)  NOT NULL,
    state       VARCHAR(4)   NOT NULL,
    region      VARCHAR(30)  NOT NULL,
    division_id NUMBER(10,0) NOT NULL REFERENCES dim_division(division_id)
);

CREATE OR REPLACE TABLE dim_user_security (
    user_email    VARCHAR(80)  NOT NULL,
    division_id   NUMBER(10,0) NOT NULL REFERENCES dim_division(division_id),
    division_name VARCHAR(30)  NOT NULL,
    access_level  VARCHAR(20)  NOT NULL,
    full_name     VARCHAR(60)  NOT NULL,
    PRIMARY KEY (user_email, division_id)
);

CREATE OR REPLACE TABLE dim_campaign (
    campaign_id    NUMBER(10,0) NOT NULL PRIMARY KEY,
    campaign_name  VARCHAR(80)  NOT NULL,
    channel_id     NUMBER(10,0) NOT NULL REFERENCES dim_channel(channel_id),
    division_id    NUMBER(10,0) NOT NULL REFERENCES dim_division(division_id),
    audience_id    NUMBER(10,0) NOT NULL REFERENCES dim_audience(audience_id),
    institution_id NUMBER(10,0) NOT NULL REFERENCES dim_institution(institution_id),
    program_group  VARCHAR(40)  NOT NULL,
    campaign_type  VARCHAR(20)  NOT NULL,
    is_branded     BOOLEAN      NOT NULL,
    start_date     DATE         NOT NULL,
    end_date       DATE
);

-- ============================================================
-- Facts
-- ============================================================

CREATE OR REPLACE TABLE fact_marketing_spend (
    spend_id       NUMBER(15,0) NOT NULL PRIMARY KEY,
    date_id        DATE         NOT NULL REFERENCES dim_date(date_id),
    channel_id     NUMBER(10,0) NOT NULL REFERENCES dim_channel(channel_id),
    campaign_id    NUMBER(10,0) NOT NULL REFERENCES dim_campaign(campaign_id),
    division_id    NUMBER(10,0) NOT NULL REFERENCES dim_division(division_id),
    institution_id NUMBER(10,0) NOT NULL REFERENCES dim_institution(institution_id),
    audience_id    NUMBER(10,0) NOT NULL REFERENCES dim_audience(audience_id),
    program_id     NUMBER(10,0) NOT NULL REFERENCES dim_program(program_id),
    geo_id         NUMBER(10,0) NOT NULL REFERENCES dim_geography(geo_id),
    impressions    NUMBER(12,0) NOT NULL,
    clicks         NUMBER(12,0) NOT NULL,
    spend          NUMBER(14,2) NOT NULL
);

CREATE OR REPLACE TABLE fact_funnel (
    funnel_id                   NUMBER(15,0) NOT NULL PRIMARY KEY,
    date_id                     DATE         NOT NULL REFERENCES dim_date(date_id),
    channel_id                  NUMBER(10,0) NOT NULL REFERENCES dim_channel(channel_id),
    campaign_id                 NUMBER(10,0) NOT NULL REFERENCES dim_campaign(campaign_id),
    division_id                 NUMBER(10,0) NOT NULL REFERENCES dim_division(division_id),
    institution_id              NUMBER(10,0) NOT NULL REFERENCES dim_institution(institution_id),
    audience_id                 NUMBER(10,0) NOT NULL REFERENCES dim_audience(audience_id),
    program_id                  NUMBER(10,0) NOT NULL REFERENCES dim_program(program_id),
    geo_id                      NUMBER(10,0) NOT NULL REFERENCES dim_geography(geo_id),
    leads                       NUMBER(12,0) NOT NULL,
    applications                NUMBER(12,0) NOT NULL,
    enrollments                 NUMBER(12,0) NOT NULL,
    expected_first_year_revenue NUMBER(14,2) NOT NULL
);

CREATE OR REPLACE TABLE fact_marketing_budget (
    budget_id        NUMBER(10,0) NOT NULL PRIMARY KEY,
    month_start_date DATE         NOT NULL REFERENCES dim_date(date_id),
    division_id      NUMBER(10,0) NOT NULL REFERENCES dim_division(division_id),
    channel_id       NUMBER(10,0) NOT NULL REFERENCES dim_channel(channel_id),
    target_spend     NUMBER(14,2) NOT NULL
);

SELECT 'DDL complete — 12 tables created' AS status;
