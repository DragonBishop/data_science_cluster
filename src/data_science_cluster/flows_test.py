"""Load one row into PostgreSQL with dlt, in a Prefect flow."""

from datetime import UTC, datetime

import dlt
from prefect import flow, task


@task
def load_row(pipeline):
    """Append the current time to table runs."""
    pipeline.run([{"loaded_at": datetime.now(UTC)}], table_name="runs")


@task
def count_rows(pipeline):
    """Return how many rows the test has loaded so far."""
    with pipeline.sql_client() as client:
        return client.execute_sql("SELECT count(*) FROM runs")[0][0]


@flow(log_prints=True)
def flows_test():
    """Load a row and print the row count."""
    pipeline = dlt.pipeline(
        "flows_test", destination="postgres", dataset_name="flows_test"
    )
    load_row(pipeline)
    print(f"rows: {count_rows(pipeline)}")


if __name__ == "__main__":
    flows_test()
