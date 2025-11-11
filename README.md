
# 🧠 Automating Azure App Service Metrics Collection

**Author:** Tiwo19
**Script:** `collect_azure_metrics.sh`
**Purpose:** Automate collection of Azure App Service and App Service Plan performance metrics using **Azure CLI** and **Bash**.

---

## 📘 Overview

In large Azure environments, manually checking metrics for dozens (or hundreds) of App Services can quickly become unmanageable.
This script automates the collection of key metrics such as **CPU usage**, **memory utilization**, **network throughput**, and **HTTP request rates**, saving them into structured CSV files ready for analysis in tools like **Excel**, **Power BI**, or **Grafana**.

The script leverages the **Azure CLI** (`az monitor metrics list`) combined with **jq** for JSON parsing and Bash automation.

---

## ⚙️ Features

✅ Collects **metrics for App Service Plans** and **App Services** across multiple subscriptions and resource groups.
✅ Automatically aggregates **average, maximum, and total** values for each metric.
✅ Outputs results into **timestamped CSV files** for easy analysis.
✅ Logs progress with detailed timestamps and success indicators.
✅ Works cross-platform on **Linux**, **macOS**, and **Windows Subsystem for Linux (WSL)**.

---

## 🧩 Prerequisites

Before running the script, ensure the following tools are installed and configured:

| Tool          | Description                                         | Installation                                                                       |
| ------------- | --------------------------------------------------- | ---------------------------------------------------------------------------------- |
| **Azure CLI** | Interface for managing Azure resources              | [Install Azure CLI](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli) |
| **jq**        | Lightweight JSON parser for command-line processing | `sudo apt install jq` (Ubuntu) / `brew install jq` (macOS)                         |
| **Bash**      | Unix shell (pre-installed on Linux/macOS)           | Available by default                                                               |

### Authentication

Run the following command before executing the script:

```bash
az login
```

Ensure the authenticated user has **read access** to Azure Monitor metrics for the listed resources.

---

## 📁 Script Structure

```
collect_azure_metrics.sh
│
├── Configuration
│   ├── Time range (start_time, end_time)
│   ├── Resource lists (App Service Plans, App Services)
│
├── Step 1: Collect App Service Plan Metrics
│   └── CPU %, Memory %, Bytes Sent/Received
│
├── Step 2: Collect App Service Metrics
│   └── CPU Time, Requests, Response Time, HTTP 2xx/4xx/5xx
│
└── Outputs
    ├── app_service_plans_metrics_<timestamp>.csv
    └── app_services_metrics_<timestamp>.csv
```

---

## 🚀 Usage

### 1️⃣ Clone or Download the Script

```bash
git clone https://github.com/your-repo/-azure-metrics-bash.git
cd azure-metrics-automation
chmod +x collect_azure_metrics.sh
```

### 2️⃣ Update Configuration

Edit the script and modify:

* `start_time` and `end_time` → Your desired time window
* Add or remove resource IDs under:

  * `plans=(...)`
  * `app_services=(...)`

Example:

```bash
start_time="2025-10-01T00:00:00Z"
end_time="2025-11-04T18:13:10Z"
```

### 3️⃣ Run the Script

```bash
./collect_azure_metrics.sh
```

### 4️⃣ Output Files

After successful execution, two CSV files will be generated:

| File                                        | Description                                    |
| ------------------------------------------- | ---------------------------------------------- |
| `app_service_plans_metrics_<timestamp>.csv` | Aggregated metrics for each App Service Plan   |
| `app_services_metrics_<timestamp>.csv`      | Aggregated metrics for individual App Services |

---

## 🧮 Metrics Collected

### App Service Plan Metrics

| Metric             | Aggregation | Description                     |
| ------------------ | ----------- | ------------------------------- |
| `CpuPercentage`    | Avg / Max   | CPU utilization across the plan |
| `MemoryPercentage` | Avg / Max   | Memory utilization percentage   |
| `BytesReceived`    | Total       | Total network inbound bytes     |
| `BytesSent`        | Total       | Total network outbound bytes    |

### App Service Metrics

| Metric                | Aggregation | Description                  |
| --------------------- | ----------- | ---------------------------- |
| `CpuTime`             | Average     | Average CPU time per hour    |
| `MemoryWorkingSet`    | Average     | Average working memory usage |
| `Requests`            | Total       | Total HTTP requests          |
| `AverageResponseTime` | Average     | Mean response time (ms)      |
| `Http2xx`             | Total       | Successful requests          |
| `Http4xx`             | Total       | Client errors                |
| `Http5xx`             | Total       | Server errors                |
| `BytesReceived`       | Total       | Network bytes received       |
| `BytesSent`           | Total       | Network bytes sent           |

---

## 📊 Example Output

**app_services_metrics_20251104_181310.csv**

```csv
Timestamp,ResourceName,ResourceGroup,Subscription,CpuTime_Avg,MemoryWorkingSet_Avg,Requests_Total,AverageResponseTime_Avg,Http2xx_Total,Http4xx_Total,Http5xx_Total,BytesReceived_Total,BytesSent_Total
2025-11-04T18:13:10Z,betty-admin-ui,betty-admin,a7150d46-0c5a-4d94-b618-58983eb70dc2,0.45,132.78,10456,205,9980,120,45,342123,289560
```

---

## 🧠 How It Works (Step-by-Step Breakdown)

### Step 1 — App Service Plan Metrics

The script iterates through the list of App Service Plans, calling Azure Monitor via the CLI:

```bash
az monitor metrics list --resource "$plan" --metric "CpuPercentage" \
  --start-time "$start_time" --end-time "$end_time" \
  --interval PT1H --aggregation Average
```

`jq` is then used to extract the numeric averages:

```bash
jq -r '[.value[0].timeseries[0].data[]? | select(.average != null) | .average] | (add / length)'
```

This calculates mean values across the entire duration.

---

### Step 2 — App Service Metrics

For each App Service, similar metrics are fetched:

```bash
az monitor metrics list --resource "$resource" --metric "Requests" \
  --aggregation Total
```

Results are appended to a CSV with clear timestamped headers.

---

## 🧰 Troubleshooting

| Issue                   | Possible Cause                    | Solution                                         |
| ----------------------- | --------------------------------- | ------------------------------------------------ |
| `az: command not found` | Azure CLI not installed           | Install using Microsoft’s official docs          |
| `jq: command not found` | jq not installed                  | `sudo apt install jq`                            |
| Empty CSV file          | No metric data in time range      | Verify start and end timestamps                  |
| `Unauthorized` errors   | Missing Azure Monitor permissions | Ensure Reader or Contributor access on resources |

---

## 🔒 Security Note

This script **reads metrics only** — it does not modify or delete any Azure resources.
Avoid sharing the script with your subscription IDs publicly unless sanitized.

---

## 📈 Next Steps

* Visualize the generated CSV data in Power BI or Grafana.
* Extend the script to include **Storage**, **Virtual Machines**, or **Databases**.
* Add a **cron job** or **Azure Automation Runbook** to schedule daily metrics collection.

---

## 🏁 License

This project is released under the **MIT License**.
You are free to use, modify, and distribute it with proper attribution.

---

Would you like me to add a **README badge section (like “Built with Azure CLI”, “Tested on Ubuntu”, etc.)** for GitHub aesthetic appeal?
