# Relatório paginado de pedidos de venda (SSRS)

![SQL Server](https://img.shields.io/badge/SQL%20Server-2019%2B-CC2927?logo=microsoftsqlserver&logoColor=white)
![SSRS](https://img.shields.io/badge/Relat%C3%B3rio-SSRS-0078D4)
![T-SQL](https://img.shields.io/badge/T--SQL-Rateio-0F766E)

Relatório paginado em **SQL Server Reporting Services** que lista cada item vendido, com imposto e frete divididos corretamente entre os itens do pedido. Usa a base de exemplo AdventureWorks2019, da Microsoft.

Desenvolvido na graduação em Engenharia de Dados da faculdade **Infnet**.

![Relatório de pedidos de venda](docs/relatorio_padrao.png)

| 976 | 2.209 | US$ 56.178,83 | 82 |
|:---:|:---:|:---:|:---:|
| pedidos em julho de 2008 | itens listados | valor total | páginas no PDF |

## Problema de negócio

O relatório original mostrava uma linha por pedido. As áreas comercial e fiscal precisavam ver **cada produto vendido**, mas o imposto e o frete só existem no total do pedido.

Ao juntar as duas tabelas, o valor do pedido se repete em cada item. Um pedido com três produtos teria o frete somado três vezes.

## A solução: dividir o valor entre os itens

```mermaid
flowchart LR
    A[Pedido<br/>imposto e frete] --> C[Junção]
    B[Itens<br/>valor de cada produto] --> C
    C --> D[Peso do item =<br/>valor do item ÷ subtotal]
    D --> E[Imposto e frete<br/>proporcionais]
    E --> F[Relatório com<br/>total correto]
```

Exemplo real do relatório, o pedido 75123:

| Produto | Valor | Imposto | Frete |
|---|---:|---:|---:|
| All-Purpose Bike Stand | 159,00 | 12,72 | 3,98 |
| Fender Set - Mountain | 21,98 | 1,76 | 0,55 |
| AWC Logo Cap | 8,99 | 0,72 | 0,22 |

Quem vale mais recebe uma parte maior. A soma das partes é o valor do pedido.

```sql
CAST(SOH.TaxAmt * (SOD.LineTotal / NULLIF(SOH.SubTotal, 0)) AS DECIMAL(18,4)) AS Valor_Imposto
```

### Quanto esse cuidado muda o resultado

Sem a divisão, os totais de imposto e frete sairiam **2,7 vezes maiores**.

![Totais com e sem rateio](docs/efeito_rateio.png)

## Vendas por região

![Vendas por região em julho de 2008](docs/vendas_regiao.png)

## Recursos do relatório

**Filtros por grupo de territórios e período.** O período padrão são os últimos 30 dias da base, e o subtítulo mostra os filtros aplicados. Exemplo com Europa, no primeiro trimestre de 2008:

![Relatório filtrado para a Europa](docs/relatorio_filtrado.png)

**Cache de 30 minutos.** Quem abre o relatório de novo nesse intervalo recebe a cópia pronta, sem repetir a consulta no banco:

![Configuração de cache no portal](docs/cache_30min.png)

**Controle de acesso.** O grupo de usuários só pode visualizar; administradores gerenciam o conteúdo:

![Permissões do relatório](docs/permissoes.png)

## Limitações

- O PDF de exemplo mostra valores arredondados em duas casas, então a soma manual das linhas difere em centavos do total.
- O período padrão cobre um mês em que a base só tem acessórios e vestuário, sem bicicletas.
- O cache exige uma credencial armazenada no servidor. Ela não faz parte do repositório.

## Estrutura do repositório

| Pasta | Conteúdo |
|---|---|
| `reports/` | Relatório final (`.rdl`) |
| `original/` | Relatório de partida, para comparação |
| `sql/` | Consultas do relatório, para testar no SSMS |
| `scripts/` | Script em PowerShell que gera o `.rdl` |
| `assets/` | Logotipo do cabeçalho |
| `docs/` | [Relatório exportado em PDF](docs/Relatorio_Renderizado_SSRS.pdf), imagens e script dos gráficos |

## Como executar

**Pré-requisitos:** SQL Server 2019 ou superior com o banco [AdventureWorks2019](https://learn.microsoft.com/sql/samples/adventureworks-install-configure) e Reporting Services.

1. No portal do Reporting Services, envie `reports/Pedidos_de_Venda_AdventureWorks.rdl`.
2. Em **Fontes de dados**, aponte para o seu servidor, com uma conta somente leitura.
3. Em **Cache**, ative a cópia por 30 minutos.
4. Em **Segurança**, dê o papel **Navegador** ao grupo de leitores.

## Outros projetos

- [Painel de vendas e margem no Power BI: antes e depois](https://github.com/moraescodecase/power-bi-analise-vendas)
- [Data Warehouse e BI de vendas de ponta a ponta (SSIS, SSAS e SSRS)](https://github.com/moraescodecase/ETL_AdventureWorks_DW)
- [Cubo OLAP de vendas (SSAS multidimensional e MDX)](https://github.com/moraescodecase/ssas-multidimensional-dw-xyz)

## Autor

João Paulo Moraes, [@moraescodecase](https://github.com/moraescodecase)
