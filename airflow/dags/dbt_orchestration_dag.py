"""
dbt_orchestration_dag.py
─────────────────────────
PURPOSE  : Orchestrate dbt model runs in Snowflake using Airflow.
           Airflow's ONLY job here is WHEN to run — dbt handles HOW.

SCHEDULE : Daily at 6 AM UTC (after ingestion pipelines complete)

FLOW:
  1. Check source freshness  (dbt source freshness)
  2. Run staging models      (dbt run --select staging)
  3. Run intermediate models (dbt run --select intermediate)
  4. Run marts               (dbt run --select marts)
  5. Run all tests           (dbt test)
  6. Generate docs           (dbt docs generate)
  7. Alert on failure        (Slack notification)
"""

from datetime import datetime, timedelta
from airflow import DAG
from airflow.operators.bash import BashOperator
from airflow.operators.python import PythonOperator
from airflow.providers.slack.operators.slack_webhook import SlackWebhookOperator
from airflow.models import Variable

# ── Configuration ────────────────────────────────────────────────────────────

DBT_PROJECT_DIR = "/opt/airflow/dbt_project"
DBT_PROFILES_DIR = "/opt/airflow/dbt_project"
DBT_TARGET = "prod"                     # always run prod in Airflow
DBT_BIN = "/usr/local/bin/dbt"

DBT_ENV = {
    "SNOWFLAKE_ACCOUNT":   Variable.get("snowflake_account"),
    "SNOWFLAKE_USER":      Variable.get("snowflake_user"),
    "SNOWFLAKE_PASSWORD":  Variable.get("snowflake_password"),
}

# Base dbt command — always include project/profiles dir and target
DBT_BASE_CMD = (
    f"{DBT_BIN} "
    f"--project-dir {DBT_PROJECT_DIR} "
    f"--profiles-dir {DBT_PROFILES_DIR} "
    f"--target {DBT_TARGET}"
)

# ── Default Args ─────────────────────────────────────────────────────────────

default_args = {
    "owner":            "data-engineering",
    "depends_on_past":  False,
    "start_date":       datetime(2024, 1, 1),
    "email_on_failure": True,
    "email_on_retry":   False,
    "retries":          1,
    "retry_delay":      timedelta(minutes=5),
}

# ── Slack Alert Helper ────────────────────────────────────────────────────────

def send_slack_alert(context):
    """Send a Slack message on task failure."""
    SlackWebhookOperator(
        task_id        = "slack_alert",
        slack_webhook_conn_id = "slack_data_alerts",
        message=(
            f":red_circle: *dbt Pipeline Failed!*\n"
            f"DAG: `{context['dag'].dag_id}`\n"
            f"Task: `{context['task'].task_id}`\n"
            f"Run ID: `{context['run_id']}`\n"
            f"Log: {context['task_instance'].log_url}"
        ),
        channel="#data-alerts",
    ).execute(context=context)


# ── DAG Definition ────────────────────────────────────────────────────────────

with DAG(
    dag_id          = "dbt_daily_run",
    description     = "Daily dbt transformation pipeline",
    default_args    = default_args,
    schedule_interval = "0 6 * * *",   # 6 AM UTC daily
    catchup         = False,
    tags            = ["dbt", "snowflake", "transformation"],
    on_failure_callback = send_slack_alert,
) as dag:

    # ── Task 1: Check source data freshness ──────────────────────────────────
    source_freshness = BashOperator(
        task_id     = "check_source_freshness",
        bash_command= f"{DBT_BASE_CMD} source freshness",
        env         = DBT_ENV,
    )

    # ── Task 2: Run staging layer ────────────────────────────────────────────
    run_staging = BashOperator(
        task_id     = "run_staging",
        bash_command= f"{DBT_BASE_CMD} run --select tag:staging",
        env         = DBT_ENV,
    )

    # ── Task 3: Test staging layer ───────────────────────────────────────────
    test_staging = BashOperator(
        task_id     = "test_staging",
        bash_command= f"{DBT_BASE_CMD} test --select tag:staging",
        env         = DBT_ENV,
    )

    # ── Task 4: Run intermediate layer ──────────────────────────────────────
    run_intermediate = BashOperator(
        task_id     = "run_intermediate",
        bash_command= f"{DBT_BASE_CMD} run --select tag:intermediate",
        env         = DBT_ENV,
    )

    # ── Task 5: Run marts layer ──────────────────────────────────────────────
    run_marts = BashOperator(
        task_id     = "run_marts",
        bash_command= f"{DBT_BASE_CMD} run --select tag:marts",
        env         = DBT_ENV,
    )

    # ── Task 6: Test all models (full test suite) ────────────────────────────
    test_all = BashOperator(
        task_id     = "test_all_models",
        bash_command= f"{DBT_BASE_CMD} test",
        env         = DBT_ENV,
    )

    # ── Task 7: Generate dbt docs ────────────────────────────────────────────
    generate_docs = BashOperator(
        task_id     = "generate_docs",
        bash_command= f"{DBT_BASE_CMD} docs generate",
        env         = DBT_ENV,
    )

    # ── Pipeline Dependencies ────────────────────────────────────────────────
    #
    #  source_freshness
    #       │
    #  run_staging ──► test_staging
    #                       │
    #                 run_intermediate
    #                       │
    #                   run_marts
    #                       │
    #                    test_all
    #                       │
    #                 generate_docs
    #

    (
        source_freshness
        >> run_staging
        >> test_staging
        >> run_intermediate
        >> run_marts
        >> test_all
        >> generate_docs
    )