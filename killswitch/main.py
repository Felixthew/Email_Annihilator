# Kill switch: unlinks billing from the project when a budget notification reports spend over budget.
# Triggered by budget messages on the billing-alerts Pub/Sub topic (see infra/guardrails.tf).
# Unlinking stops every paid service in the project. Re-link in the Console (Billing) to recover.
import base64
import json
import os

import functions_framework
from google.cloud import billing_v1

PROJECT_ID = os.environ.get("PROJECT_ID", "")


def over_budget(notification: dict) -> bool:
    """
    :param notification: decoded budget notification (has costAmount and budgetAmount)
    :return: True if actual spend is above the budget
    """
    return float(notification["costAmount"]) > float(notification["budgetAmount"])


@functions_framework.cloud_event
def stop_billing(cloud_event):
    data = base64.b64decode(cloud_event.data["message"]["data"]).decode("utf-8")
    notification = json.loads(data)
    cost, budget = notification["costAmount"], notification["budgetAmount"]

    if not over_budget(notification):
        print(f"Under budget ({cost} <= {budget}), nothing to do")
        return

    client = billing_v1.CloudBillingClient()
    name = f"projects/{PROJECT_ID}"
    if not client.get_project_billing_info(name=name).billing_enabled:
        print("Billing already disabled")
        return

    client.update_project_billing_info(
        name=name,
        project_billing_info=billing_v1.ProjectBillingInfo(billing_account_name=""),
    )
    print(f"Over budget ({cost} > {budget}): billing unlinked from {PROJECT_ID}")
