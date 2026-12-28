# Relatório Paginado Corporativo no SSRS (AdventureWorks): Rateio Anti-Fan-Out em T-SQL, Parâmetros Dinâmicos, Cache e Governança RBAC

![SQL Server](https://img.shields.io/badge/Microsoft_SQL_Server-2019-CC2927?style=for-the-badge&logo=microsoftsqlserver&logoColor=white)
![SSRS](https://img.shields.io/badge/SSRS-Reporting_Services_(.rdl)-0078D4?style=for-the-badge&logo=microsoft&logoColor=white)
![T-SQL](https://img.shields.io/badge/T--SQL-Anti_Fan--Out_Allocation-0F766E?style=for-the-badge)
![Governance](https://img.shields.io/badge/Governan%C3%A7a-Cache_30m_%2B_RBAC-7C3AED?style=for-the-badge)

> Evolução completa, publicação e governança de relatório paginado corporativo (**RDL / SQL Server Reporting Services**) sobre o banco **AdventureWorks2019**, resolvendo a armadilha clássica de *fan-out* financeiro entre cabeçalho e itens de pedido, implementando parâmetros dinâmicos de território e período, prototipagem visual corporativa, **cache de servidor de 30 minutos** e controle de acesso **RBAC (`BUILTIN\Users` → `Navegador`)**.

---

## Arquivos Essenciais do Projeto

O projeto é o arquivo `.rdl` em `reports/`. Os arquivos `.html` em `src/` e `prototipo/` são apenas a fonte da documentação em PDF e o protótipo visual do layout.

| Arquivo | O que é |
| :--- | :--- |
| [`reports/Pedidos_de_Venda_AdventureWorks.rdl`](reports/Pedidos_de_Venda_AdventureWorks.rdl) | **Relatório final**: arquivo `.rdl` pronto para publicar no SSRS ou abrir no Report Builder. |
| [`sql/datasets_do_relatorio.sql`](sql/datasets_do_relatorio.sql) | Consultas T-SQL dos datasets (Grupos, Datas, Subtítulo e Pedidos), prontas para testar no SSMS. |
| [`original/Pedidos de Venda.rdl e Exercicio-SSRS.zip`](original/Pedidos%20de%20Venda.rdl) | Relatório de partida e pacote base, para comparar o antes e o depois. |
| [`scripts/gerar_rdl.ps1`](scripts/gerar_rdl.ps1) | Script que gera e valida o XML do `.rdl`. |
| [`docs/Documentacao_Tecnica_SSRS_Pedidos_Venda.pdf`](docs/Documentacao_Tecnica_SSRS_Pedidos_Venda.pdf) | Documentação completa: consultas, parâmetros, cache e segurança. |
| [`docs/Relatorio_Renderizado_SSRS.pdf`](docs/Relatorio_Renderizado_SSRS.pdf) | Amostra real do relatório exportado pelo servidor SSRS. |

---

## Sumário

1. [Contexto e Desafio de Engenharia de Relatórios](#1-contexto-e-desafio-de-engenharia-de-relatórios)
2. [Arquitetura da Solução e Solução Anti-Fan-Out (Didático)](#2-arquitetura-da-solução-e-solução-anti-fan-out-didático)
3. [Evidências Visuais do Relatório e Governança SSRS](#3-evidências-visuais-do-relatório-e-governança-ssrs)
4. [Estrutura do Repositório](#4-estrutura-do-repositório)
5. [Como Implantar e Executar no SSRS](#5-como-implantar-e-executar-no-ssrs)
6. [Documentação Técnica e Exportação em PDF](#6-documentação-técnica-e-exportação-em-pdf)
7. [Competências Demonstradas](#7-competências-demonstradas)

---

## 1. Contexto e Desafio de Engenharia de Relatórios

Enquanto dashboards interativos (Power BI) atendem à exploração executiva resumida, operações comerciais, fiscais e de auditoria dependem de **relatórios paginados (`.rdl`) no SQL Server Reporting Services (SSRS)** capazes de listar milhares de itens de pedidos com precisão contábil, cabeçalhos repetidos por página, exportação fiel em PDF/Excel e controle rígido de carga sobre o banco transacional.

Partindo de um relatório legado básico (`original/Pedidos de Venda.rdl`) que exibia apenas o cabeçalho dos pedidos (`Sales.SalesOrderHeader`), o projeto evoluiu a solução para o nível granular de item vendido (`Sales.SalesOrderDetail` + `Production.Product`) sem inflar os totais financeiros de imposto e frete, adicionando filtragem temporal parametrizada, identidade visual corporativa, cache compartilhado e segurança no Portal Web do SSRS.

---

## 2. Arquitetura da Solução e Solução Anti-Fan-Out (Didático)

```mermaid
flowchart LR
    subgraph AW["SQL Server (AdventureWorks2019)"]
        SOH[("Sales.SalesOrderHeader<br/>TaxAmt, Freight, SubTotal")]
        SOD[("Sales.SalesOrderDetail<br/>OrderQty, LineTotal")]
        PRD[("Production.Product<br/>Name")]
        TER[("Sales.SalesTerritory<br/>Group, Name")]
        SOH --> SOD --> PRD
        SOH --> TER
    end

    subgraph RDL["Pedidos_de_Venda_AdventureWorks.rdl"]
        DS1["Dataset: Grupos<br/>(Multivalor @Grupo)"]
        DS2["Dataset: Datas<br/>(Limites @DataInicial / @DataFinal)"]
        DS3["Dataset: Subtitulo<br/>(STRING_AGG Dinâmico)"]
        DS4["Dataset: Pedidos<br/>(Rateio Proporcional Anti-Fan-Out)"]
    end

    subgraph Server["Portal Web SSRS (/Reports)"]
        CACHE["Política de Cache<br/>Expiração: 30 minutos<br/>(Credencial Read-Only Armazenada)"]
        SEC["Segurança RBAC<br/>BUILTIN\Users → Navegador"]
    end

    AW --> DS1 & DS2 & DS3 & DS4 --> CACHE --> SEC
```

### 2.1. Resolvendo a Armadilha de *Fan-Out* em Junções Cabeçalho × Item
No modelo `AdventureWorks`, os campos `TaxAmt` (Imposto) e `Freight` (Frete) existem apenas no **cabeçalho do pedido (`SalesOrderHeader`)**, enquanto um pedido possui $N$ linhas em **`SalesOrderDetail`**.
- **O Erro Clássico (*Fan-Out*)**: se a consulta simplesmente trouxer `SOH.TaxAmt` e `SOH.Freight` em cada linha do `JOIN` com `SalesOrderDetail`, um pedido com 10 itens terá seu imposto e seu frete **multiplicados por 10** no `Sum()` do rodapé do relatório!
- **A Solução Matemática Implementada (Rateio Proporcional pelo Peso do Item)**:
  Cada item recebe exatamente sua fração proporcional ao `SubTotal` do pedido ($\text{Peso}_i = \frac{\text{LineTotal}_i}{\text{SubTotal}}$):
  $$\text{Imposto Rateado}_i = \text{TaxAmt} \times \frac{\text{LineTotal}_i}{\text{NULLIF}(\text{SubTotal}, 0)}, \qquad \text{Frete Rateado}_i = \text{Freight} \times \frac{\text{LineTotal}_i}{\text{NULLIF}(\text{SubTotal}, 0)}$$
  Como $\sum_{i=1}^{N} \frac{\text{LineTotal}_i}{\text{SubTotal}} = 1$, a soma das linhas detalhadas no SSRS fecha **centavo a centavo** com o total contábil oficial dos pedidos!

### 2.2. Parâmetros Dinâmicos e Subtítulo Contextual com `STRING_AGG`
- **Dataset `Datas`**: consulta `MIN(OrderDate)`, `MAX(OrderDate)` e `DATEADD(DAY, -30, MAX(OrderDate))` para popular automaticamente os valores padrão dos parâmetros `@DataInicial` e `@DataFinal`.
- **Dataset `Subtitulo`**: utiliza `STRING_AGG(Grupo, '; ') WITHIN GROUP (ORDER BY Grupo)` combinado com `CONVERT(VARCHAR(10), @DataInicial, 103)` para estampar no cabeçalho de todas as páginas exatamente os territórios e o intervalo filtrados pelo usuário na emissão.

### 2.3. Cache de 30 Minutos e Pré-requisito de Credenciais Armazenadas
O SSRS proíbe cache compartilhado em relatórios que utilizam autenticação integrada repassada do usuário final (*Windows Integrated Security* delegada), pois diferentes usuários poderiam ter permissões distintas no banco.
- Para habilitar **cache em memória de 30 minutos** no Portal SSRS, a fonte de dados foi configurada com **credencial SQL dedicada somente-leitura (`db_datareader`) armazenada com segurança no Report Server**, reduzindo drasticamente a carga de I/O no banco transacional em horários de pico.

---

## 3. Evidências Visuais do Relatório e Governança SSRS

| Relatório Renderizado (Período Padrão) | Teste de Filtro Dinâmico (Europe — Q1/2008) |
| :---: | :---: |
| ![Render Padrão](prints/08_relatorio_render_ssrs_p1.png) | ![Render Filtrado](prints/09_relatorio_filtrado_ssrs.png) |

| Configuração de Cache de 30 Minutos no Portal SSRS | Governança RBAC (`BUILTIN\Users` → `Navegador`) |
| :---: | :---: |
| ![Cache 30m](prints/05_ssrs_cache_30min.png) | ![Segurança SSRS](prints/06_ssrs_seguranca_users.png) |

---

## 4. Estrutura do Repositório

```text
ssrs-relatorio-pedidos-venda-adventureworks/
├── README.md                                                     # Documentação técnica e explicação didática
├── assets/
│   ├── logo_infnet.png                                           # Ativo visual original de referência de paleta
│   └── logo_infnet_ssrs.png                                      # Logo otimizada embutida em Base64 no RDL
├── docs/
│   ├── Documentacao_Tecnica_SSRS_Pedidos_Venda.pdf               # Documentação completa de arquitetura, SQL, cache e segurança
│   └── Relatorio_Renderizado_SSRS.pdf                            # Exportação PDF real gerada pelo motor do SSRS
├── original/
│   ├── Exercicio-SSRS.zip                                        # Pacote base inicial antes da evolução
│   └── Pedidos de Venda.rdl                                      # Relatório legado original (apenas nível de cabeçalho)
├── prints/                                                       # Capturas reais do Portal SSRS, parâmetros, cache, RBAC e ReportViewer
├── prototipo/
│   └── prototipo_layout_corporativo.html                         # Protótipo HTML/CSS da hierarquia tipográfica e paleta cromática
├── reports/
│   └── Pedidos_de_Venda_AdventureWorks.rdl                       # Relatório paginado final evoluído pronto para deploy
├── scripts/
│   └── gerar_rdl.ps1                                             # Script PowerShell reprodutível de construção/validação XML RDL
├── sql/
│   └── datasets_do_relatorio.sql                                 # Consultas T-SQL dos datasets do relatório
└── src/
    └── relatorio_documentacao_ssrs.html                          # Fonte HTML da documentação técnica
```

---

## 5. Como Implantar e Executar no SSRS

### Pré-requisitos
- **SQL Server 2019+** com o banco **AdventureWorks2019** restaurado.
- **SQL Server Reporting Services (SSRS 2019+)** configurado (ou Visual Studio com extensão *Microsoft Reporting Services Projects* / *Report Builder*).

### Passo a Passo
1. Abra o Portal Web do SSRS (`http://localhost/Reports`) e faça upload de [`reports/Pedidos_de_Venda_AdventureWorks.rdl`](reports/Pedidos_de_Venda_AdventureWorks.rdl) (ou abra-o no *Report Builder* / Visual Studio).
2. Em **Gerenciar → Fontes de Dados**, aponte a conexão para sua instância local com o catálogo `AdventureWorks2019` utilizando uma conta de leitura armazenada.
3. Em **Gerenciar → Armazenamento em Cache**, habilite o cache de relatório com expiração de **30 minutos**.
4. Em **Gerenciar → Segurança**, atribua o papel **Navegador (*Browser*)** ao grupo de leitores desejado.

---

## 6. Documentação Técnica e Exportação em PDF

- 📄 [**Documentacao_Tecnica_SSRS_Pedidos_Venda.pdf**](docs/Documentacao_Tecnica_SSRS_Pedidos_Venda.pdf) — Relatório técnico detalhando todas as consultas SQL, estrutura XML RDL, configuração de cache e segurança.
- 📄 [**Relatorio_Renderizado_SSRS.pdf**](docs/Relatorio_Renderizado_SSRS.pdf) — Amostra real do relatório paginado exportado diretamente pelo servidor SSRS.

---

## 7. Competências Demonstradas

- Desenvolvimento de relatórios paginados corporativos em **SSRS (`.rdl` / XML RDL 2016)**.
- Modelagem de consultas **T-SQL** com reconciliação contábil e prevenção de *fan-out* (*rateio proporcional*).
- Administração de **Report Server**: políticas de cache em memória, credenciais armazenadas e segurança RBAC.

---

### Contexto Acadêmico e Autoria

Projeto desenvolvido na graduação em **Engenharia de Dados — Instituto Infnet** (disciplina de *Visualização de Dados e Dashboards com Power BI e SSRS*).

- **Autor:** [@moraescodecase](https://github.com/moraescodecase)
