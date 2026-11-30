# GRUPO 2 - Data Management and Business Intelligence

*Proyecto para la materia de Data Management And Business Intelligence de la Maestria en Ciencia de Datos e Inteligencia Artificial de la UAGRM.*

Solución de Inteligencia de Negocios construida de forma incremental sobre la base de datos **Pubs** (editorial / venta de libros), usando SQL Server, SQL Server Database Projects (Visual Studio) y, en las siguientes entregas, Integration Services (ETL) y el modelo OLAP.

| Semana | Entrega | Proyecto |
|---|---|---|
| 1 | Base de datos transaccional (OLTP) en un SQL Server Project | `PubsOLTP` |
| 2 | **Diseño e implementación del almacén de datos (Data Warehouse)** | `PubsDW` |
| 3 | ETL (Integration Services) | *pendiente* |
| 4 | Cubo / capa de visualización | *pendiente* |

## Estructura del repositorio

```
GRUPO-2-Data-Management-and-BI/
├── PubsBI.slnx                    # Solución de Visual Studio con ambos proyectos
├── PubsOLTP/                      # Semana 1: base de datos transaccional (pubs)
│   ├── dbo/Tables                 # Tablas con columna [RowVersion]
│   ├── dbo/Views                  # Vista titleview
│   ├── dbo/Stored Procedures      # Reportes de Pubs y Get*ChangeByRowVersion (extracción incremental)
│   ├── dbo/User Defined Types     # Tipos de datos propios: id, tid, empid
│   └── Security                   # Esquema [staging]
├── PubsDW/                        # Semana 2: Data Warehouse (modelo estrella)
│   ├── Schema/Security/schemas    # Esquema [staging]
│   ├── Schema/Tables/dbo          # Dimensiones, hechos, puente y PackageConfig
│   ├── Schema/Tables/staging      # Área de ensayo (staging)
│   ├── Schema/Programmability     # Procedimientos de merge y de control del ETL
│   └── Scripts                    # Post-deployment: DimDate y PackageConfig
└── Files/SQL_Scripts/             # Los mismos objetos como scripts para SSMS
    ├── 1_OLTP/
    └── 2_DW/
```
## Docente

- Ing. Msc. Marcelo Claure

## Integrantes - Grupo 2

- Álvaro Rojas Machuca
- Iván Daniel Aramayo Valeriano
- Janet Jael Martínez
- Rodrigo Ojeda Ajata

## Semana 1: Diseño e implementación de la base de datos (OLTP)

### Elección de la base de datos

De las bases sugeridas (NorthWind, Bookstore, Pubs) se eligió **Pubs**. Pubs registra los libros (`titles`), sus autores, las editoriales que los publican, las tiendas que los venden y las ventas. Es un modelo pequeño y completo para construir sobre él toda la solución de BI. Además, a diferencia de AdventureWorks, no tiene proyectos de BI ya terminados.

### Implementación en un SQL Server Database Project

1. Se restauró `Pubs.bak` en SQL Server.
2. Se creó un proyecto **SQL Server Database Project** en Visual Studio (`PubsOLTP`, destino SQL Server 2025 / `Sql170`, intercalación `Modern_Spanish_CI_AS`).
3. Con **Import → Database** se importó el esquema completo. El proyecto contiene **solo la estructura**, sin datos, como pide la tarea. Cada objeto queda en su propio archivo `.sql`, organizado por esquema y tipo de objeto (`dbo/Tables`, `dbo/Views`, `dbo/Stored Procedures`, `dbo/User Defined Types`, `Security`).
4. Se preparó la base para la carga incremental hacia el warehouse, según lo recomendado en la sesión síncrona:
   - Se agregó una columna **`[RowVersion] ROWVERSION`** a todas las tablas. SQL Server la actualiza automáticamente en cada `INSERT`/`UPDATE` y permite saber qué registros cambiaron desde la última carga.
   - Se crearon los procedimientos de extracción incremental `GetDatabaseRowVersion` y `Get*ChangeByRowVersion`.
5. Al publicar (**Publish**) el proyecto, SQL Server aplica sobre la base `pubs` los cambios de estructura (por ejemplo, las columnas `RowVersion`) sin perder los datos existentes.

### Modelo entidad-relación (normalizado)

```mermaid
erDiagram
    publishers ||--o{ titles      : "pub_id"
    publishers ||--o| pub_info    : "pub_id"
    publishers ||--o{ employee    : "pub_id"
    jobs       ||--o{ employee    : "job_id"
    titles     ||--o{ titleauthor : "title_id"
    authors    ||--o{ titleauthor : "au_id"
    titles     ||--o{ roysched    : "title_id"
    titles     ||--o{ sales       : "title_id"
    stores     ||--o{ sales       : "stor_id"
    stores     ||--o{ discounts   : "stor_id"

    sales {
        char4 stor_id PK,FK
        varchar20 ord_num PK
        tid title_id PK,FK
        datetime ord_date
        smallint qty
        varchar12 payterms
    }
    titles {
        tid title_id PK
        varchar80 title
        char12 type
        char4 pub_id FK
        money price
        money advance
        int royalty
        int ytd_sales
        datetime pubdate
    }
    stores {
        char4 stor_id PK
        varchar40 stor_name
        varchar40 stor_address
        varchar20 city
        char2 state
        char5 zip
    }
    publishers {
        char4 pub_id PK
        varchar40 pub_name
        varchar20 city
        char2 state
        varchar30 country
    }
    authors {
        id au_id PK
        varchar40 au_lname
        varchar20 au_fname
        char12 phone
        varchar20 city
        char2 state
        bit contract
    }
    titleauthor {
        id au_id PK,FK
        tid title_id PK,FK
        tinyint au_ord
        int royaltyper
    }
    roysched {
        tid title_id FK
        int lorange
        int hirange
        int royalty
    }
    discounts {
        varchar40 discounttype
        char4 stor_id FK
        smallint lowqty
        smallint highqty
        decimal discount
    }
    employee {
        empid emp_id PK
        varchar20 fname
        varchar30 lname
        smallint job_id FK
        tinyint job_lvl
        char4 pub_id FK
        datetime hire_date
    }
    jobs {
        smallint job_id PK
        varchar50 job_desc
        tinyint min_lvl
        tinyint max_lvl
    }
    pub_info {
        char4 pub_id PK,FK
        image logo
        text pr_info
    }
```

### Objetos del proyecto

| Tipo | Objetos | Descripción |
|---|---|---|
| Tablas (11) | `sales`, `titles`, `stores`, `publishers`, `authors`, `titleauthor`, `roysched`, `discounts`, `employee`, `jobs`, `pub_info` | Todas con columna `[RowVersion]` |
| Tipos de usuario (3) | `id`, `tid`, `empid` | Tipos de datos propios de Pubs para los identificadores de autor, título y empleado |
| Vista (1) | `titleview` | Títulos con sus autores, precio y ventas del año |
| Trigger (1) | `employee_insupd` | Valida que el `job_lvl` del empleado esté en el rango permitido por su puesto (`jobs`) |
| Procedimientos originales (4) | `byroyalty`, `reptq1`, `reptq2`, `reptq3` | Reportes de Pubs (regalías y precios/ventas por editorial y tipo) |
| Procedimientos de extracción | `GetDatabaseRowVersion`, `GetStoresChangeByRowVersion`, `GetTitleChangeByRowVersion`, `GetSalesChangeByRowVersion`, `GetAuthorChangeByRowVersion`, `GetTitleAuthorChangeByRowVersion` | Devuelven solo las filas que cambiaron entre dos posiciones de `RowVersion` (ver Semana 2) |
| Esquema | `staging` | Creado en la Semana 1 como preparación para el área de ensayo |

### Conceptos aplicados

- **Modelo entidad-relación normalizado:** cada entidad tiene su propia tabla (las editoriales no se repiten dentro de cada libro, los autores no se repiten por cada libro, etc.). Así se evita la redundancia y cada dato se actualiza en un solo lugar. Es el diseño ideal para un sistema **transaccional (OLTP)**, orientado a la escritura (`INSERT`/`UPDATE`/`DELETE`).
- **Relación maestro-detalle y muchos a muchos:** `titleauthor` resuelve la relación N:M entre libros y autores, y guarda el orden del autor y su % de regalías.
- **Integridad:** llaves primarias (simples y compuestas, como en `sales`: tienda + orden + título), llaves foráneas, restricciones `CHECK` (formatos de `au_id`, `emp_id`, `zip`, `pub_id`), valores `DEFAULT` y un trigger de validación.
- **Índices:** índices clustered en las llaves primarias (en `employee`, el clustered está sobre el nombre del empleado) y non-clustered en las columnas de búsqueda y de JOIN (`aunmind`, `titleidind`, `titleind`, `auidind`).
- **Base de datos como código:** el esquema está versionado en un SQL Server Project, de modo que se puede compilar, comparar y publicar en cualquier servidor.

### Limitación del OLTP para reportes (motivación de la Semana 2)

Una consulta de análisis sobre el modelo normalizado necesita varios JOINs. Por ejemplo, para ver ventas por editorial hay que pasar por `sales → titles → publishers`, y para ver ventas por autor, por `sales → titles → titleauthor → authors`. Además, esa lectura compite con las transacciones del sistema (bloqueos). Por eso, en la Semana 2 se diseña un **Data Warehouse** desnormalizado y orientado a la lectura.

## Semana 2: Diseño del Data Warehouse

### Análisis del OLTP

En Pubs, la tabla con mayor **transaccionalidad** es `sales`: registra *quién* vende (tienda `stor_id`), *qué* se vende (libro `title_id`), *cuándo* (`ord_date`) y *cuánto* (`qty`). El resto de las tablas (`stores`, `titles`, `publishers`, `authors`, etc.) crece muy poco con el tiempo. Por eso son las candidatas a convertirse en **dimensiones de análisis**.

El tema (dominio de negocio) del warehouse es **Ventas de libros**. Se siguió el enfoque de **Ralph Kimball** (modelo estrella orientado a temas).

### Modelo estrella

```mermaid
erDiagram
    FactSales }o--|| DimDate   : "OrderDateKey"
    FactSales }o--|| DimStore  : "StoreSK"
    FactSales }o--|| DimTitle  : "TitleSK"
    DimTitle  ||--o{ BridgeTitleAuthor : "TitleSK"
    DimAuthor ||--o{ BridgeTitleAuthor : "AuthorSK"

    FactSales {
        char4 StoreID PK "degenerada"
        varchar20 OrderNumber PK "degenerada"
        varchar6 TitleID PK "degenerada"
        int OrderDateKey FK
        int StoreSK FK
        int TitleSK FK
        int Quantity "medida"
        money UnitPrice "medida"
        money SalesAmount "medida"
        varchar12 PayTerms
        date OrderDate
    }
    DimDate {
        int DateKey PK "AAAAMMDD"
        date FullDate
        nvarchar DayNameOfWeek
        nvarchar MonthName
        tinyint CalendarQuarter
        tinyint CalendarSemester
        smallint CalendarYear
    }
    DimStore {
        int StoreSK PK "llave subrogada"
        char4 StoreID "llave de negocio"
        varchar StoreName
        varchar StoreAddress
        varchar City
        char2 State
        char5 ZipCode
        varchar DiscountType
        decimal Discount
    }
    DimTitle {
        int TitleSK PK "llave subrogada"
        varchar6 TitleID "llave de negocio"
        varchar Title
        varchar TitleType
        varchar PublisherName "absorbido de publishers"
        varchar PublisherCity
        varchar PublisherCountry
        money Price
        date PublishedDate
    }
    DimAuthor {
        int AuthorSK PK "llave subrogada"
        varchar11 AuthorID "llave de negocio"
        varchar FirstName
        varchar LastName
        varchar City
        char2 State
        bit Contract
    }
    BridgeTitleAuthor {
        int TitleSK PK
        int AuthorSK PK
        tinyint AuthorOrder
        int RoyaltyPercentage "factor de ponderación"
    }
```

### Correspondencia OLTP → DW

| Objeto DW | Tipo | Origen en Pubs (OLTP) | Decisión de diseño |
|---|---|---|---|
| `FactSales` | Hechos | `sales` (+ `titles.price`) | Grano: una fila por tienda + orden + título. `SalesAmount = qty * price` |
| `DimDate` | Dimensión | *(implícita)* `sales.ord_date` | Llave `AAAAMMDD`, cargada una sola vez (1990–2030). `DateKey = 0` = desconocida |
| `DimStore` | Dimensión | `stores` + `discounts` | Se desnormaliza el descuento de la tienda dentro de la dimensión |
| `DimTitle` | Dimensión | `titles` + `publishers` | La editorial se **absorbe** como atributos del libro (igual que marca/categoría en producto). Se evita un JOIN |
| `DimAuthor` | Dimensión | `authors` | Permite reportes por autor |
| `BridgeTitleAuthor` | Puente | `titleauthor` | Un libro tiene N autores (relación muchos a muchos). `RoyaltyPercentage` reparte las ventas entre los autores |
| `PackageConfig` | Control ETL | - | Última `RowVersion` cargada por tabla (carga incremental) |
| `staging.*` | Área de ensayo | - | Tablas sin PK ni índices. Reciben los registros existentes que cambiaron, antes del merge |

**Tablas del OLTP que se descartan:** `employee` y `jobs` (los empleados pertenecen a las editoriales y no participan en la venta), `pub_info` (logo/imagen y texto libre, sin valor analítico) y `roysched` (tabla de configuración de escalas de regalías). Como no se van a hacer reportes con ellas, no necesitan dimensión. El modelo se puede extender con otra tabla de hechos si el negocio lo requiere.

### Conceptos aplicados

- **Desnormalización:** `publishers` se absorbe en `DimTitle` y `discounts` en `DimStore`. Así, una consulta típica (ventas por tienda y tipo de libro) necesita solo 2 a 3 JOINs, frente a 4 o más en el OLTP.
- **Llaves subrogadas (`*SK`, `IDENTITY`):** desacoplan el warehouse de las llaves del OLTP y dejan preparado el modelo para *Slowly Changing Dimensions*. La llave de negocio (`StoreID`, `TitleID`, `AuthorID`) se conserva para el *lookup* del ETL.
- **Dimensiones degeneradas:** `StoreID`, `OrderNumber` y `TitleID` en `FactSales` identifican el hecho para poder actualizarlo (merge).
- **Carga incremental por `RowVersion`:** el ETL trae solo los registros con `RowVersion` entre `LastRowVersion` (de `PackageConfig`) y `DBTS` (`GetDatabaseRowVersion`). Luego actualiza `PackageConfig`.
- **Área de ensayo (staging) en dos pasos:** los registros nuevos se insertan directo en la dimensión o en los hechos. Los registros existentes que cambiaron van a `staging.*` y se sincronizan con `DW_Merge*`.

### Cambios al proyecto OLTP (Semana 1) para alinearlo con el DW

- `GetSalesChangeByRowVersion`: `OrderDateKey` ahora se calcula en formato `AAAAMMDD` (antes eran segundos desde 1970 y no enlazaba con `DimDate`). Además se agregan `UnitPrice` y `SalesAmount`.
- `GetTitleChangeByRowVersion`: ahora devuelve **una fila por título** con la editorial desnormalizada. Antes el JOIN con autores y regalías duplicaba los títulos.
- Nuevos: `GetAuthorChangeByRowVersion` y `GetTitleAuthorChangeByRowVersion`.
- Se eliminó la referencia fija `[pubs].[dbo]...` para que los procedimientos funcionen con cualquier nombre de base de datos.

## Cómo desplegar

**Opción A: Visual Studio (SQL Server Database Project)**
1. Abrir `PubsBI.slnx`.
2. Clic derecho en `PubsOLTP` → **Publish** sobre la base `pubs` restaurada desde `Pubs.bak`.
3. Clic derecho en `PubsDW` → **Publish** a una base nueva, por ejemplo `PubsDW`. El post-deployment carga `DimDate` y `PackageConfig`. No se cargan datos de negocio, eso lo hará el ETL.

**Opción B: SSMS (scripts)**
1. `Files/SQL_Scripts/1_OLTP/01_Pubs-GetChangesByRowVersion.sql` (sobre `pubs`, que ya debe tener las columnas `RowVersion`).
2. `Files/SQL_Scripts/2_DW/01_PubsDW-Schema.sql` → `02_Populate_DimDate.sql` → `03_Patch_DimDate.sql` → `04_Populate_PackageConfig.sql`.

### Consulta de ejemplo sobre el modelo estrella

```sql
-- Ventas por año, tienda y tipo de libro
SELECT dd.CalendarYear, ds.StoreName, dt.TitleType,
       SUM(f.Quantity) AS Cantidad, SUM(f.SalesAmount) AS Monto
FROM dbo.FactSales f
JOIN dbo.DimStore ds ON ds.StoreSK  = f.StoreSK
JOIN dbo.DimTitle dt ON dt.TitleSK  = f.TitleSK
JOIN dbo.DimDate  dd ON dd.DateKey  = f.OrderDateKey
GROUP BY dd.CalendarYear, ds.StoreName, dt.TitleType
ORDER BY 1, 2, 3;

-- Ventas atribuidas por autor (ponderadas por % de regalías, vía tabla puente)
SELECT da.FirstName + ' ' + da.LastName AS Autor,
       SUM(f.SalesAmount * b.RoyaltyPercentage / 100.0) AS MontoAtribuido
FROM dbo.FactSales f
JOIN dbo.BridgeTitleAuthor b ON b.TitleSK  = f.TitleSK
JOIN dbo.DimAuthor        da ON da.AuthorSK = b.AuthorSK
GROUP BY da.FirstName, da.LastName
ORDER BY MontoAtribuido DESC;
```
