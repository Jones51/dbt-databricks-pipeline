# Production Job Posting Pipeline (v2) - dbt + Databricks

![P2 Pipeline Architecture](img/p2_pipeline.png)

a production dbt pipeline on datavricks over 843097 raw job posting scrapes, rebuilt by a scheduled job with zero secrets

shape medalion  layers into a tested star schema

tracks a year of salary with SCD2(specify what this is) snapshots

loads incrmentally and runs itself on a scheduled databricks job

v2 of this pipeline - v1 link

