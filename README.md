# 🤖 RPA de Cotações Diárias com n8n + Python

Projeto do desafio **"Criando um Processo de RPA com n8n e Python"** (DIO).

## Problema
Todo dia útil alguém consulta manualmente cotações (USD, EUR, BTC), copia para uma planilha e envia por e-mail. É um processo repetitivo e sujeito a erro.

## Solução
O **n8n** orquestra e agenda; o **Python** (FastAPI) é o robô que coleta os dados e gera o relatório.

```mermaid
flowchart LR
    A[Schedule 08h seg-sex] --> B[HTTP POST /executar]
    B -->|sucesso| C[E-mail com resumo]
    B -->|falha| D[E-mail de alerta]
    B -.-> P[(Python: coleta API + gera XLSX)]
```

| Componente | Responsabilidade |
|---|---|
| n8n | Agendamento, chamada do robô, envio de e-mail, tratamento de erro |
| Python / FastAPI (`rpa/app.py`) | Coleta cotações (AwesomeAPI), gera `relatorio_AAAAMMDD.xlsx`, devolve JSON com resumo |
| Docker Compose | Sobe n8n e robô na mesma rede |

## Estrutura
```
rpa-n8n-python/
├── docker-compose.yml
├── rpa/            # app.py, Dockerfile, requirements.txt
├── workflows/      # rpa-cotacoes.json (importar no n8n)
└── output/         # relatórios gerados (ignorado no git)
```

## Como executar
```bash
git clone https://github.com/marcos-data-engineer/rpa-n8n-python.git
cd rpa-n8n-python
docker compose up -d --build
```
1. Teste o robô: `curl -X POST http://localhost:8000/executar`
2. Abra o n8n em http://localhost:5678 e crie a conta local.
3. **Workflows → Import from file** → `workflows/rpa-cotacoes.json`.
4. Configure a credencial SMTP nos nós de e-mail e ajuste os endereços.
5. Execute manualmente (*Test workflow*) e depois ative o workflow.

Relatórios ficam em `./output` e também em `http://localhost:8000/relatorio/<nome>.xlsx`.

## Tratamento de erros
O nó HTTP usa a saída de erro (`continueErrorOutput`): se a API falhar, o n8n envia um alerta em vez de parar silenciosamente.

## Próximos passos
- Trocar o e-mail por Telegram/Slack
- Adicionar scraping com Playwright de fontes sem API
- Persistir histórico em banco e gerar gráficos

## Referência
Inspirado no formato de exemplo prático da DIO (n8n + Python), com tema e implementação próprios.
