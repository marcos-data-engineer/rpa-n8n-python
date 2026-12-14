# 🤖 Daily FX Quotes RPA with n8n + Python

Practical RPA project demonstrating **n8n workflow orchestration + Python (FastAPI) execution**.

## Problem
Every business day, someone manually checks currency exchange rates (USD, EUR, BTC), copies them into a spreadsheet, and sends a summary to the team. It is repetitive and error-prone.

## Solution
**n8n** handles scheduling, error handling, and alerts; **Python (FastAPI)** acts as the worker bot that collects quotes and generates the Excel report. Summaries are delivered via **Telegram**.

```mermaid
flowchart LR
    A[Schedule 08:00 Mon-Fri] --> B[HTTP POST /executar]
    M[Manual Trigger] --> B
    B -->|success| C[Telegram: summary]
    B -->|error| D[Telegram: alert]
    B -.-> P[(Python: fetch API + build XLSX)]
```

| Component | Responsibility |
|---|---|
| `n8n` | Scheduling, triggering the worker, Telegram delivery, error handling |
| Python / FastAPI (`rpa/app.py`) | Fetches quotes (AwesomeAPI), generates `relatorio_AAAAMMDD.xlsx`, returns JSON summary |
| Docker Compose | Runs the RPA worker (and optionally an `n8n` instance) |

## Evidence (Live Run)

**n8n Workflow**
![Workflow](docs/01-workflow.png)

**Successful Execution (Green Nodes)**
![Execution](docs/02-execucao-sucesso.png)

**Execution History**
![Executions](docs/03-execucoes.png)

**Python Worker Output (JSON with quotes and XLSX filename)**
![Worker Output](docs/04-output-robo.png)

## Structure
```text
rpa-n8n-python/
├── docker-compose.yml
├── rpa/            # app.py, Dockerfile, requirements.txt
├── workflows/      # rpa-cotacoes.json (import into n8n)
├── tests/          # run_test.sh (end-to-end test with temporary n8n)
├── docs/           # screenshots
└── output/         # generated reports (gitignored)
```

## How to Run

### 1. Start the Worker
```bash
git clone https://github.com/marcos-data-engineer/rpa-n8n-python.git
cd rpa-n8n-python
docker compose up -d --build rpa
curl -X POST http://localhost:8000/executar
```
Reports are saved in `./output` and served at `http://localhost:8000/relatorio/<filename>.xlsx`.

> **Fedora/SELinux:** the bind mount uses `:z` so the container can write to `./output`.

### 2. Import into n8n
Use your existing `n8n` instance or start one with `docker compose --profile with-n8n up -d`.

1. **Workflows → Import from file** → `workflows/rpa-cotacoes.json`.
2. Set `TELEGRAM_BOT_TOKEN` and `TELEGRAM_CHAT_ID` as environment variables (**never commit secrets**), and set `N8N_BLOCK_ENV_ACCESS_IN_NODE=false`.
3. If `n8n` runs in Docker on Linux, reach the worker via `host.docker.internal:8000` (add `extra_hosts: ["host.docker.internal:host-gateway"]`).
4. Click **Execute workflow**, then activate the schedule.

### 3. End-to-End Test (Optional)
```bash
ENV_FILE=/path/to/.env tests/run_test.sh
```
Starts the worker and a temporary `n8n` on port `5679`, imports and runs the workflow, then cleans up temporary files. Remove the test container with `docker rm -f n8n_rpa_test`.

## Error Handling
The HTTP node uses `continueErrorOutput`: if the worker or upstream API fails, `n8n` sends a Telegram alert instead of failing silently.

## Lessons Learned
- `docker --env-file` **does not strip quotes** around values (`TOKEN="abc"`), which caused 404 errors on the Telegram API.
- Running `n8n import:workflow` while migrations are still in progress raises `SQLITE_BUSY`; the test waits for migrations to finish.
- Under SELinux, bind mounts require `:z`.
