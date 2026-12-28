"""Gráficos do README, calculados do relatório exportado (docs/Relatorio_Renderizado_SSRS.pdf).

pip install -r docs/requirements.txt
python docs/gerar_graficos.py
"""

import re
from pathlib import Path

import matplotlib.pyplot as plt
import pandas as pd
import pymupdf

RAIZ = Path(__file__).resolve().parent.parent
SAIDA = RAIZ / "docs"
AZUL, CINZA, TINTA, TINTA_SUAVE, VERMELHO = "#2a78d6", "#b9b8b2", "#0b0b0b", "#52514e", "#c2410c"
plt.rcParams["text.parse_math"] = False  # "$" é cifrão, não fórmula


def br(valor: float, casas: int = 1) -> str:
    return f"{valor:,.{casas}f}".replace(",", "_").replace(".", ",").replace("_", ".")


def salvar(fig, nome: str, titulo: str, subtitulo: str, nota: str) -> None:
    """Aplica título, subtítulo e fonte no mesmo lugar em todos os gráficos e salva o PNG."""
    altura = fig.get_figheight()
    fig.get_layout_engine().set(rect=(0, 0.42 / altura, 1, 1 - 1.3 / altura))
    fig.text(0.015, 1 - 0.14 / altura, titulo, va="top", fontsize=14, fontweight="bold", color=TINTA)
    fig.text(0.015, 1 - 0.48 / altura, subtitulo, va="top", fontsize=10.5, color=TINTA_SUAVE)
    fig.text(0.015, 0.12 / altura, nota, fontsize=8.5, color=TINTA_SUAVE)
    fig.savefig(SAIDA / f"{nome}.png", dpi=150, facecolor="white")
    plt.close(fig)


def limpar(ax, eixo_valor: str) -> None:
    """Remove o eixo de valores (os números já estão nas marcas) e as bordas."""
    getattr(ax, f"{eixo_valor}axis").set_visible(False)
    ax.spines[["top", "right", "left", "bottom"]].set_visible(False)
    ax.tick_params(length=0, labelsize=10)


def barras_h(ax, nomes, valores, rotulos, cores, folga: float = 1.3) -> None:
    marcas = ax.barh(list(nomes), list(valores), color=cores, height=0.66)
    ax.bar_label(marcas, rotulos, padding=5, fontsize=10, color=TINTA)
    ax.invert_yaxis()
    ax.set_xlim(0, max(valores) * folga)
    limpar(ax, "x")


def barras_v(ax, nomes, valores, rotulos, cores, folga: float = 1.18) -> None:
    marcas = ax.bar(list(nomes), list(valores), color=cores, width=0.68)
    ax.bar_label(marcas, rotulos, padding=3, fontsize=9.5, color=TINTA)
    ax.set_ylim(0, max(valores) * folga)
    limpar(ax, "y")

FONTE = "Fonte: relatório exportado pelo SSRS, julho de 2008 (AdventureWorks2019, em US$)."
# Linha "Total Geral" do relatório. As linhas do PDF já vêm arredondadas em centavos.
TOTAL = {"produto": 50840.63, "imposto": 4067.25, "frete": 1271.06}
REGIOES = {"Canada": "Canadá", "Northwest": "EUA (Noroeste)", "Southwest": "EUA (Sudoeste)",
           "Southeast": "EUA (Sudeste)", "Australia": "Austrália", "United Kingdom": "Reino Unido",
           "Germany": "Alemanha", "France": "França"}


def carregar() -> pd.DataFrame:
    """Lê as linhas da tabela do PDF: região, data, pedido, produto, quantidade e quatro valores."""
    with pymupdf.open(RAIZ / "docs" / "Relatorio_Renderizado_SSRS.pdf") as pdf:
        celulas = [c.strip() for pagina in pdf for c in pagina.get_text().split("\n")]
    linhas = []
    for i in range(1, len(celulas) - 1):
        if re.fullmatch(r"\d\d/\d\d/\d{4}", celulas[i]) and re.fullmatch(r"\d{5}", celulas[i + 1]):
            j = i + 2
            while not re.fullmatch(r"[\d,]+", celulas[j]):
                j += 1
            valores = [float(c.replace("$", "").replace(",", "")) for c in celulas[j + 1:j + 4]]
            linhas.append((celulas[i - 1], celulas[i + 1], *valores))
    return pd.DataFrame(linhas, columns=["regiao", "pedido", "produto", "imposto", "frete"])


def rateio(df: pd.DataFrame) -> None:
    pedidos = df.groupby("pedido").agg(itens=("produto", "size"), produto=("produto", "sum"))
    repeticao = (pedidos["produto"] * pedidos["itens"]).sum() / pedidos["produto"].sum()
    fig, eixos = plt.subplots(1, 2, figsize=(10, 4), layout="constrained")
    for ax, coluna in zip(eixos, ["imposto", "frete"]):
        certo, inflado = TOTAL[coluna], TOTAL[coluna] * repeticao
        barras_v(ax, ["Com rateio", "Sem rateio"], [certo, inflado],
                 [f"US$ {br(certo, 0)}", f"US$ {br(inflado, 0)}\n({br(inflado / certo)}×)"], [AZUL, VERMELHO], 1.3)
        ax.set_title(f"Total de {coluna}", loc="left", fontsize=10.5, color=TINTA)
    salvar(fig, "efeito_rateio", "Sem o rateio, imposto e frete sairiam quase três vezes maiores",
           f"{br(len(pedidos), 0)} pedidos com {br(len(df), 0)} itens. Sem rateio = valor do pedido repetido em cada item",
           FONTE + " Imposto e frete são proporcionais ao valor dos produtos.")


def regioes(df: pd.DataFrame) -> None:
    total = df.groupby("regiao")["produto"].sum().sort_values(ascending=False)
    fig, ax = plt.subplots(figsize=(9, 4.6), layout="constrained")
    barras_h(ax, [REGIOES[r] for r in total.index], total,
             [f"US$ {br(v, 0)}  ({br(v / total.sum() * 100)}%)" for v in total], [AZUL] + [CINZA] * (len(total) - 1), 1.35)
    salvar(fig, "vendas_regiao", "O Canadá lidera as vendas de julho de 2008",
           "Valor dos produtos por região de venda", FONTE)


def main() -> None:
    plt.switch_backend("Agg")
    df = carregar()
    rateio(df)
    regioes(df)


if __name__ == "__main__":
    main()
