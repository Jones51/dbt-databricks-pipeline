# Job Postings Pipeline (v2) - dbt + Databricks

[![dbt checks](https://github.com/Jones51/dbt-databricks-pipeline/actions/workflows/ci.yml/badge.svg?branch=master)](https://github.com/Jones51/dbt-databricks-pipeline/actions/workflows/ci.yml)
[![dbt docs](https://img.shields.io/badge/dbt_docs-live-blue)](https://jones51.github.io/dbt-databricks-pipeline/)
![Databricks](https://img.shields.io/badge/warehouse-Databricks-FF3621)

![Pipeline architecture](img/p2_pipeline.png)

A dbt pipeline on **Databricks** over 843,097 raw job-posting scrapes, run by a weekly scheduled Databricks Job.

- Models the data in layers into a tested star schema with 491,140 jobs at a declared grain
- Keeps posting history with SCD2 snapshots: 504,591 version rows
- Loads the fact table incrementally

> **v2 of this pipeline.** [v1 (DuckDB + GitHub Actions)](https://github.com/Jones51/dbt-duckdb-pipeline) built the first marts. v2 takes the job-postings data to a cloud warehouse, adding a star schema, SCD2 history, incremental loads and a scheduled job.
>
> **Credits:** built following Luke Barousse's course [dbt for Data Analytics & Engineering - Full Course with 2 Projects](https://www.youtube.com/watch?v=1Bf049kXV2g). The project design, the dataset, the ingestion script and the two diagrams in `img/` come from or follow the [course repository](https://github.com/lukebarousse/dbt_Analytics_Engineering_Course).

## 🎯 Business problem

Job postings arrive as repeated scrapes with salaries written as free text and details that change over time. This pipeline turns them into tables that answer which skills are in demand, what each company posts and pays, and how a posting changed between scrapes.

## 🧰 What I built

| What I built | How | Where to look |
| --- | --- | --- |
| **Star schema** | fact, dimensions and a job-skill bridge | [`analytics/models/marts/`](analytics/models/marts/) |
| **SCD2 snapshots** | `check` strategy on 13 content columns, with a backfill query | [`snapshots.yml`](analytics/snapshots/snapshots.yml) · [backfill](scripts/backfill_job_postings_snapshot.sql) |
| **Incremental fact** | merge on `job_id`, filtered by `search_date` | [`fct_job_postings.sql`](analytics/models/marts/fct_job_postings.sql) |
| **Macros** | a salary parser and a schema-name override | [`analytics/macros/`](analytics/macros/) |
| **Tests** | generic, custom generic, singular and one unit test | [`staging.yml`](analytics/models/staging/staging.yml) · [`analytics/tests/`](analytics/tests/) |
| **Environments** | `dev` and `prod` as Unity Catalog catalogs | Databricks |
| **Orchestration** | weekly Databricks Job, no tokens stored in the repo | [Production](#-production) |

---

## ⚙️ The dbt pipeline

Data flows from raw tables to staging, intermediate and marts, while a snapshot records history from staging.

![dbt lineage graph](img/lineage.png)

| dbt feature | Use in this project |
| --- | --- |
| Declared sources | `source('jobs', 'raw_job_postings')` and `source('jobs', 'raw_job_skills')` |
| Jinja loop | one benefit flag per keyword in a list |
| Custom macro | `parse_salary()` reads minimum and maximum from the salary text |
| Package | `dbt_utils` |
| Built-in override | `generate_schema_name`, so schemas are named after their layer |
| Seed | `skill_categories`, the skill taxonomy |
| Unit test | salary parsing for a range, a single value and no salary |
| Warning tests | unexpected schedule types and yearly USD salaries of 1M or more are flagged without stopping the build |
| `persist_docs` | model and column descriptions are written to Unity Catalog |

---

## 🚀 Production

A Databricks Job scheduled weekly runs the whole pipeline from this repository:

1. `load_raw`: [`scripts/load_raw.py`](scripts/load_raw.py) downloads the dataset into a Unity Catalog Volume and creates the raw tables
2. `dbt_build`: `dbt deps`, `dbt debug` and `dbt build`

Local runs write to the `dev` catalog; the job writes to `prod`.

![Databricks Job with the load_raw and dbt_build tasks on a weekly schedule](img/databricks_job.png)

On every push and pull request, [GitHub Actions](.github/workflows/ci.yml) parses the dbt project without connecting to a warehouse. Models and data tests run in Databricks.

---

## 📸 Snapshots

The fact table keeps the latest scrape of each job. The snapshot table keeps its versions (SCD2):

- **504,591** version rows for **491,140** jobs, **10,187** of them with changes
- **2,756** postings changed their salary between scrapes

---

## 📖 Docs

Lineage, descriptions and column tests: **[jones51.github.io/dbt-databricks-pipeline](https://jones51.github.io/dbt-databricks-pipeline/)**

---

## 💻 Run it yourself

You need [uv](https://docs.astral.sh/uv/) and a Databricks workspace (the [Free Edition](https://www.databricks.com/learn/free-edition) works).

1. In Databricks, run [`scripts/load_raw.py`](scripts/load_raw.py) as a notebook to create the raw tables.
2. Create the `dev` catalog.
3. Add a `databricks` profile to `~/.dbt/profiles.yml` with your own values. Never commit it.

```yaml
databricks:
  target: dev
  outputs:
    dev:
      type: databricks
      catalog: dev
      schema: default
      host: <your-workspace-host>
      http_path: <your-warehouse-http-path>
      auth_type: oauth
```

4. Build:

```bash
uv sync
cd analytics
uv run dbt deps
uv run dbt debug
uv run dbt build
```

Optional: after the first build, run [`scripts/backfill_job_postings_snapshot.sql`](scripts/backfill_job_postings_snapshot.sql) in the SQL editor to rebuild the snapshot history in `dev`.

---

## 🗺️ Next steps

- Run `dbt build` against a test catalog in CI
- Add source freshness checks
- Add analyses on posting changes and salaries
- Publish a dashboard on top of the marts

---

## 📁 Project layout

```text
.
├── .github/workflows/ci.yml   # parses the dbt project
├── analytics/
│   ├── models/                # staging → intermediate → marts
│   ├── snapshots/             # SCD2
│   ├── seeds/                 # skill taxonomy
│   ├── macros/
│   ├── tests/
│   └── analyses/
├── scripts/                   # raw load and snapshot backfill
├── docs/                      # published dbt docs
└── img/
```
