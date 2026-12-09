"""Robô RPA: coleta cotações, gera relatório XLSX e expõe via API para o n8n."""
import os
from datetime import datetime

import requests
from fastapi import FastAPI, HTTPException
from fastapi.responses import FileResponse
from openpyxl import Workbook

API_URL = "https://economia.awesomeapi.com.br/json/last/USD-BRL,EUR-BRL,BTC-BRL"
OUT_DIR = os.getenv("OUT_DIR", "/data")

app = FastAPI(title="RPA Cotações")


def coletar() -> list[dict]:
    r = requests.get(API_URL, timeout=15)
    r.raise_for_status()
    return [
        {
            "par": v["code"] + "/" + v["codein"],
            "compra": float(v["bid"]),
            "venda": float(v["ask"]),
            "variacao_pct": float(v["pctChange"]),
            "atualizado_em": v["create_date"],
        }
        for v in r.json().values()
    ]


def gerar_xlsx(dados: list[dict]) -> str:
    os.makedirs(OUT_DIR, exist_ok=True)
    wb = Workbook()
    ws = wb.active
    ws.title = "Cotações"
    ws.append(list(dados[0].keys()))
    for d in dados:
        ws.append(list(d.values()))
    path = os.path.join(OUT_DIR, f"relatorio_{datetime.now():%Y%m%d}.xlsx")
    wb.save(path)
    return path


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/executar")
def executar():
    try:
        dados = coletar()
        path = gerar_xlsx(dados)
    except Exception as e:  # o n8n trata o erro via ramo de falha
        raise HTTPException(status_code=502, detail=str(e))
    resumo = "\n".join(
        f"{d['par']}: R$ {d['compra']:.2f} ({d['variacao_pct']:+.2f}%)" for d in dados
    )
    return {"dados": dados, "resumo": resumo, "arquivo": os.path.basename(path)}


@app.get("/relatorio/{nome}")
def relatorio(nome: str):
    path = os.path.join(OUT_DIR, os.path.basename(nome))
    if not os.path.exists(path):
        raise HTTPException(status_code=404, detail="não encontrado")
    return FileResponse(path)
