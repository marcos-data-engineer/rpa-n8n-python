# 🤖 RPA de Cotações Diárias com n8n + Python

Projeto do desafio **"Criando um Processo de RPA com n8n e Python"** (DIO).

## Problema
Todo dia útil alguém consulta manualmente cotações (USD, EUR, BTC), copia para uma planilha e envia o resumo para o time. É repetitivo e sujeito a erro.

## Solução
O **n8n** orquestra e agenda; o **Python** (FastAPI) é o robô que coleta os dados e gera o relatório. O resumo chega por **Telegram**.

```mermaid
flowchart LR
    A[Schedule 08h seg-sex] --> B[HTTP POST /executar]
    M[Execução manual] --> B
    B -->|sucesso| C[Telegram: resumo]
    B -->|falha| D[Telegram: alerta]
    B -.-> P[(Python: coleta API + gera XLSX)]
```

| Componente | Responsabilidade |
|---|---|
| n8n | Agendamento, chamada do robô, envio no Telegram, tratamento de erro |
| Python / FastAPI (`rpa/app.py`) | Coleta cotações (AwesomeAPI), gera `relatorio_AAAAMMDD.xlsx`, devolve JSON com resumo |
| Docker Compose | Sobe o robô (e, opcionalmente, um n8n) |

## Evidências (teste real)

**Workflow no n8n**
![Workflow](docs/01-workflow.png)

**Execução com sucesso (nós verdes)**
![Execução](docs/02-execucao-sucesso.png)

**Histórico de execuções**
![Execuções](docs/03-execucoes.png)

**Saída do robô Python (JSON com as cotações e o nome do XLSX)**
![Output do robô](docs/04-output-robo.png)

## Estrutura
```
rpa-n8n-python/
├── docker-compose.yml
├── rpa/            # app.py, Dockerfile, requirements.txt
├── workflows/      # rpa-cotacoes.json (importar no n8n)
├── tests/          # run_test.sh (teste ponta a ponta com n8n temporário)
├── docs/           # screenshots
└── output/         # relatórios gerados (ignorado no git)
```

## Como executar

### 1. Subir o robô
```bash
git clone https://github.com/marcos-data-engineer/rpa-n8n-python.git
cd rpa-n8n-python
docker compose up -d --build rpa
curl -X POST http://localhost:8000/executar
```
O relatório fica em `./output` e em `http://localhost:8000/relatorio/<nome>.xlsx`.

> **Fedora/SELinux:** o volume usa o sufixo `:z` para permitir a escrita em `./output`.

### 2. n8n
Use o seu n8n, ou suba um com `docker compose --profile with-n8n up -d`.

1. **Workflows → Import from file** → `workflows/rpa-cotacoes.json`.
2. O workflow lê o token do bot pelas variáveis de ambiente `TELEGRAM_BOT_TOKEN` e `TELEGRAM_CHAT_ID` (**nunca versione esses valores**). No n8n, defina também `N8N_BLOCK_ENV_ACCESS_IN_NODE=false`.
3. Se o n8n rodar em Docker, o robô é acessado por `host.docker.internal:8000` (adicione `extra_hosts: ["host.docker.internal:host-gateway"]` no Linux).
4. Execute com **Execute workflow** e depois publique para ativar o agendamento.

### 3. Teste ponta a ponta (opcional)
```bash
ENV_FILE=/caminho/do/.env tests/run_test.sh
```
Sobe o robô, cria um n8n **temporário** na porta 5679, importa e executa o workflow. O token é lido do `.env` informado para um arquivo temporário apagado ao final. Remova o n8n de teste com `docker rm -f n8n_rpa_test`.

## Tratamento de erros
O nó HTTP usa a saída de erro (`continueErrorOutput`): se o robô ou a API falhar, o n8n envia um alerta no Telegram em vez de parar silenciosamente.

## Lições aprendidas
- `docker --env-file` **não remove aspas** de valores (`TOKEN="abc"`), o que causava 404 na API do Telegram.
- Rodar `n8n import:workflow` enquanto o servidor ainda faz migrações gera `SQLITE_BUSY`; o teste espera as migrações terminarem.
- Em SELinux, bind mounts precisam de `:z`.

## Próximos passos
- Scraping com Playwright de fontes sem API
- Persistir histórico em banco e gerar gráficos
- Enviar o XLSX como anexo no Telegram

## Referência
Inspirado no formato de exemplo prático da DIO (n8n + Python), com tema e implementação próprios.
