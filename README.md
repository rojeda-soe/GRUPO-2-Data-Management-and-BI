# GRUPO 2 - Data Management and Business Intelligence

*Proyecto para la materia de Data Management And Business Intelligence de la Maestria en Ciencia de Datos e Inteligencia Artificial de la UAGRM.*

Solución de Inteligencia de Negocios construida de forma incremental sobre la base de datos **Pubs** (editorial / venta de libros), usando SQL Server, SQL Server Database Projects (Visual Studio) y, en las siguientes entregas, Integration Services (ETL) y el modelo OLAP.

| Semana | Entrega | Proyecto |
|---|---|---|
| 1 | Base de datos transaccional (OLTP) en un SQL Server Project | `PubsOLTP` |
| 2 | Diseño e implementación del almacén de datos (Data Warehouse) | `PubsDW` |
| 3 | Paquete ETL (Integration Services) + Job de SQL Server Agent | `PubsETL` |
| 4 | **Modelo tabular (Analysis Services) + Dashboard de Power BI** | `PubsOLAP`,

## Estructura del repositorio

```
GRUPO-2-Data-Management-and-BI/
├── PubsBI.slnx                    # Solución de Visual Studio con los cuatro proyectos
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
├── PubsETL/                       # Semana 3: proyecto Integration Services (ETL)
│   ├── PubsETL.dtproj             # Proyecto SSIS (modelo de despliegue por proyecto)
│   ├── DimStore.dtsx              # Paquete: stores + discounts   → DimStore
│   ├── DimTitle.dtsx              # Paquete: titles + publishers  → DimTitle
│   ├── DimAuthor.dtsx             # Paquete: authors              → DimAuthor
│   ├── BridgeTitleAuthor.dtsx     # Paquete: titleauthor          → BridgeTitleAuthor
│   └── FactSales.dtsx             # Paquete: sales                → FactSales
├── PubsOLAP/                      # Semana 4: proyecto Analysis Services (modelo tabular)
│   ├── PubsOLAP.smproj            # Proyecto tabular (despliega la base PubsOLAP)
│   └── PubsOLAP.bim               # Modelo: tablas, relaciones, columnas calculadas, medidas DAX,
│                                  #         jerarquías, perspectivas y rol
├── PubsDashboard/                 # Semana 4: dashboard de Power BI (formato PBIP, conexión en vivo a PubsOLAP)
│   ├── PubsDashboard.pbip         # Abrir este archivo con Power BI Desktop
│   ├── PubsDashboard.Report/      # Páginas y visuales (formato PBIR, JSON)
│   └── PubsDashboard.SemanticModel/modelReference.json  # Conexión: localhost / PubsOLAP / Model
└── Files/SQL_Scripts/             # Los mismos objetos como scripts para SSMS
    ├── 1_OLTP/
    ├── 2_DW/
    ├── 3_JOB/                     # Job de SQL Server Agent que orquesta el ETL
    └── 4_OLAP/                    # Permisos para procesar el modelo y consultas DAX de prueba
```
## Docente

- Ing. Msc. Marcelo Claure

## Integrantes - Grupo 2

- Álvaro Rojas Machuca
- Iván Daniel Aramayo Valeriano
- Janeth Hael Martinez Sarzuri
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

## Semana 3: Paquete ETL (Integration Services)

El proyecto **`PubsETL`** (SQL Server Integration Services) mueve los datos de `pubs` (OLTP) hacia `PubsDW` (modelo estrella). Tiene **un paquete por tabla** del warehouse y sigue el patrón de **carga incremental por `RowVersion`** visto en clase. Así, en cada ejecución solo viajan los registros que se insertaron o cambiaron desde la última carga (procesamiento por lotes, modelo *pull*).

### Conexiones

Cada paquete usa dos Connection Managers OLE DB (proveedor **Microsoft OLE DB Driver for SQL Server**, `MSOLEDBSQL`, autenticación de Windows):

| Connection Manager | Servidor | Base de datos | Rol |
|---|---|---|---|
| `Source.PubsOLTP` | `localhost` | `pubs` | Origen (OLTP) |
| `Target.PubsDW` | `localhost` | `PubsDW` | Destino (warehouse) |

Ajuste al OLTP en esta semana: `GetSalesChangeByRowVersion` devuelve `qty` como `INT`, igual que `FactSales.Quantity`. Así el flujo no necesita una conversión de tipos (`smallint` → `int`).

Variables de cada paquete (Int64): `User::dbts` (posición actual de la base OLTP) y `User::lastRowVersion` (última posición cargada).

### Flujo de control (igual en los 5 paquetes)

```
Get Database RowVersion ─► Get LastRowVersion ─► Clean-up staging ─► Load <Tabla> (Data Flow) ─► Sync Staging ─► Update config
```

| Paso | Tipo | Conexión | Qué hace |
|---|---|---|---|
| Get Database RowVersion | Execute SQL Task | Source | `EXECUTE dbo.GetDatabaseRowVersion` → `User::dbts` (fin del rango) |
| Get LastRowVersion | Execute SQL Task | Target | `EXECUTE dbo.GetLastPackageRowVersion @tableName='<Tabla>'` → `User::lastRowVersion` (inicio del rango) |
| Clean-up staging | Execute SQL Task | Target | `TRUNCATE TABLE staging.<tabla>` |
| Load &lt;Tabla&gt; | Data Flow Task | Source → Target | Extrae, busca llaves subrogadas y carga (ver abajo) |
| Sync Staging | Execute SQL Task | Target | `EXECUTE dbo.DW_Merge<Tabla>`: aplica los cambios del staging (`UPDATE`) |
| Update config | Execute SQL Task | Target | `EXECUTE dbo.UpdateLastPackageRowVersion '<Tabla>', ?` con el parámetro 0 = `User::dbts` |

### Flujo de datos de las dimensiones (`DimStore`, `DimTitle`, `DimAuthor`)

```
OLE DB Source: Get<...>ChangeByRowVersion(@startRow = lastRowVersion, @endRow = dbts)
        │
     Lookup <Dim> (por llave de negocio → devuelve la SK)
     ┌──┴──────────────────────┐
 No Match (registro NUEVO)   Match (registro EXISTENTE que cambió)
     │                          │
 OLE DB Destination          OLE DB Destination
 → dbo.Dim<...> (INSERT;     → staging.<tabla> (con la SK)
   la SK la genera IDENTITY)   → luego "Sync Staging" hace el UPDATE
```

### Flujo de datos de la tabla puente y de hechos

`BridgeTitleAuthor` y `FactSales` primero **resuelven las llaves subrogadas** con lookups encadenados configurados como *Fail component*. Si una venta trae una tienda o un título que no existe en la dimensión, la data es inconsistente y el paquete falla en lugar de cargar basura. Después, un último lookup contra la propia tabla decide si la fila es nueva o existente:

| Paquete | Lookups de llaves subrogadas | Lookup final (nuevo vs. existente) |
|---|---|---|
| `BridgeTitleAuthor` | `DimTitle` (TitleID → TitleSK), `DimAuthor` (AuthorID → AuthorSK) | `BridgeTitleAuthor` por (TitleSK, AuthorSK) |
| `FactSales` | `DimStore` (StoreID → StoreSK), `DimTitle` (TitleID → TitleSK) | `FactSales` por (StoreID, OrderNumber, TitleID) |

### Orden de ejecución y orquestación (SQL Server Agent)

Las dimensiones se cargan antes que la tabla puente y la de hechos, porque estas necesitan las llaves subrogadas:

```
DimStore → DimTitle → DimAuthor → BridgeTitleAuthor → FactSales
```

`Files/SQL_Scripts/3_JOB/PubsETL-Job.sql` crea el job **`PubsETL-Job`**. Tiene 5 pasos (uno por paquete, desde el catálogo `\SSISDB\Pubs\PubsETL`), cada uno con *on success → siguiente paso* y *on failure → terminar con error*, y una programación **cada 1 minuto**. Así el warehouse queda **eventualmente consistente** con el OLTP sin bloquear las transacciones del sistema.

### Pruebas realizadas

Los 5 paquetes se ejecutaron con `dtexec` (SQL Server Integration Services) contra `pubs` y `PubsDW`:

| Prueba | Resultado |
|---|---|
| Carga inicial (`LastRowVersion = 0`) | DimStore 6, DimTitle 18, DimAuthor 23, BridgeTitleAuthor 25, FactSales 21 filas: igual que el OLTP. Totales: 493 unidades y $6,676.90 (cuadran con `sales × titles.price`) |
| Cambios en el OLTP: nombre de tienda, nombre de editorial, teléfono de autor, % de regalías, cantidad de una venta | Propagados por *staging + merge* a DimStore, a los 6 títulos de la editorial (DimTitle), a DimAuthor, a BridgeTitleAuthor y a FactSales |
| Inserciones en el OLTP: tienda nueva y venta nueva de esa tienda | Insertadas en DimStore y FactSales (con `OrderDateKey = 20261206`) en la misma corrida |
| Segunda corrida sin cambios | No inserta ni duplica nada (solo actualiza `PackageConfig`) |

## Semana 4: Modelo tabular (Analysis Services)

El proyecto `PubsOLAP` es un modelo tabular de Analysis Services (nivel de compatibilidad 1600, modo *In-Memory* / VertiPaq) construido sobre `PubsDW`. Es la capa semántica: oculta los detalles técnicos del warehouse (llaves subrogadas, IDs, columnas de control), usa nombres de negocio en español y define las métricas con DAX, de modo que Excel o Power BI solo arrastran campos y medidas ya validadas.

### Origen de datos

| Propiedad | Valor |
|---|---|
| Origen | `SQL/localhost;PubsDW`: origen estructurado (Power Query) hacia `PubsDW` en `localhost` |
| Credenciales | *Impersonate Service Account* (Windows): Analysis Services lee el DW con su propia cuenta de servicio, así no se guarda ningún usuario ni contraseña en el repositorio. En Visual Studio (área de trabajo integrada) esa cuenta es el usuario de Windows; en el servidor es `NT Service\MSSQLServerOLAPService`, que recibe permiso con `Files/SQL_Scripts/4_OLAP/01_PubsOLAP-Permisos.sql` |
| Particiones | Una por tabla, con una consulta M `Source{[Schema="dbo",Item="<tabla>"]}` (no se importan las tablas `staging` ni `PackageConfig`) |
| Despliegue | Servidor `localhost`, base `PubsOLAP`, cubo `Model` |

### Tablas del modelo

| Tabla (modelo) | Origen (DW) | Visible para el usuario | Columnas calculadas |
|---|---|---|---|
| **Ventas** | `FactSales` | Número de Orden, Condición de Pago + todas las medidas | **Tamaño de Venta**: Pequeña (1-10), Mediana (11-30) o Grande (> 30) ejemplares |
| **Fecha** | `DimDate` | Año, Semestre, Trimestre, Mes, Día de la Semana, Fecha | Marcada como **tabla de fechas** (habilita funciones de inteligencia de tiempo). Mes y Día ordenados por su número |
| **Tienda** | `DimStore` | Tienda, Ciudad, Estado | **Descuento de Tienda** (tipo y % del descuento, o "Sin descuento") |
| **Título** | `DimTitle` | Título, Editorial, Ciudad y País Editorial, Precio de Lista | **Categoría** (tipo de libro en español), **Rango de Precio** (Económico / Estándar / Premium), **Año de Publicación** |
| **Autor** | `DimAuthor` | Ciudad, Estado | **Autor** (`CONCATENATE` de nombre y apellido), **Con Contrato** (Sí/No) |
| *Título Autor* (oculta) | `BridgeTitleAuthor` | — | — |

Las llaves (`*SK`, `*ID`, `DateKey`) y las columnas numéricas del hecho (`Quantity`, `SalesAmount`...) están **ocultas**: el usuario no las suma directamente, usa las medidas. Así el cálculo queda cerrado en el modelo y nadie puede cambiar la agregación (por ejemplo, "promedio de SalesAmount" en vez de suma).

### Relaciones

```
                 Fecha                       Tienda
                   │ 1                          │ 1
                   │                            │
                   ▼ *                        * ▼
                Ventas ─────────────────────────┘
                   │ *
                   ▼ 1
                 Título ◄══(ambas direcciones)══ Título Autor ───► Autor
                   1                          *        *        1
```

- `Ventas[OrderDateKey]` → `Fecha[DateKey]`, `Ventas[StoreSK]` → `Tienda[StoreSK]`, `Ventas[TitleSK]` → `Título[TitleSK]`.
- **Muchos a muchos Título–Autor**: la tabla puente se relaciona con `Título` con **filtro cruzado en ambas direcciones**, así un filtro sobre `Autor` llega a la puente, de ahí a `Título` y de ahí a `Ventas`.

### Medidas DAX (26, organizadas en carpetas)

| Carpeta | Medidas |
|---|---|
| Básicas | Cantidad Total, Monto Ventas, Órdenes (distintas por tienda + número de orden), Líneas de Venta, Precio Promedio, Ticket Promedio, Títulos Vendidos, Tiendas con Ventas |
| Por Tamaño de Venta | Cantidad y Monto de Venta Pequeña / Mediana / Grande (`CALCULATE` con filtro sobre la columna calculada) |
| Por Condición de Pago | Monto Net 30, Monto Net 60, Monto Contra Factura |
| Porcentajes | % Monto del Total (`ALL`), % Ventas Grandes, % Pago Contra Factura |
| Tiempo | Monto Año Anterior (`SAMEPERIODLASTYEAR`), Variación Anual %, Monto Acumulado Año (`TOTALYTD`) |
| Autores | **Monto Ventas Autor** y **Cantidad Vendida Autor** (ponderadas por el % de regalías de la puente), Títulos del Autor |

`Monto Ventas Autor = SUMX('Título Autor', DIVIDE('Título Autor'[RoyaltyPercentage], 100) * [Monto Ventas])`: un libro con dos autores al 50% reparte su venta entre ambos. Sin la ponderación, `[Monto Ventas]` por autor cuenta la venta completa para cada coautor y la suma de autores supera el total real.

### Jerarquías, perspectivas y rol

- **Jerarquías**: Fecha → *Calendario* (Año › Semestre › Trimestre › Mes); Tienda → *Ubicación* (Estado › Ciudad › Tienda); Título → *Por Categoría* (Categoría › Título) y *Por Editorial* (País › Editorial › Título); Autor → *Ubicación* (Estado › Ciudad › Autor).
- **Perspectivas**: *Ventas* (tiempo, tiendas, títulos y medidas de ventas) y *Autores* (autores, títulos y medidas ponderadas), para mostrar a cada usuario solo lo que necesita.
- **Rol** *Lectores* con permiso de lectura, para agregar a los usuarios de negocio.

### Dashboard de Power BI (`PubsDashboard`)

Reporte de Power BI guardado como **proyecto PBIP** (archivos de texto JSON, versionables en GitHub) que se conecta **en vivo** (*Live Connection*) al modelo tabular: no copia datos, cada visual envía consultas DAX a `PubsOLAP` en Analysis Services. La conexión está en `PubsDashboard.SemanticModel/modelReference.json`:

```
Data Source=localhost;Initial Catalog=PubsOLAP;Cube=Model   (connectionType: analysisServicesDatabaseLive)
```

| Página | Visuales |
|---|---|
| **Resumen de Ventas** | Segmentadores de Año y Tienda · Tarjetas: Monto de Ventas, Ejemplares Vendidos, Órdenes, Ticket Promedio · Columnas: Ventas por Año · Barras: Ventas por Tienda · Anillo: Ventas por Condición de Pago · Barras: Ventas por Categoría · Columnas: Ejemplares por Tamaño de Venta |
| **Autores y Títulos** | Segmentador de Categoría · Tabla: Ventas por Autor (monto y ejemplares **ponderados** por regalías, títulos del autor) · Barras: Ventas por Editorial · Matriz: Categoría › Título con Monto, Cantidad y % del Total · Anillo: Ejemplares por Rango de Precio |

Todos los visuales usan solo **medidas del modelo** (no agregaciones implícitas), así los números del dashboard son los mismos que en cualquier otra herramienta conectada al cubo.

**Abrir:** con el modelo `PubsOLAP` ya desplegado en `localhost`, abrir `PubsDashboard/PubsDashboard.pbip` en Power BI Desktop (versión reciente; si lo pide, habilitar *Archivo → Opciones → Características de vista previa → Power BI Project (.pbip) save option* y *Store reports using enhanced metadata format (PBIR)*). Para cambiar el servidor: *Transformar datos → Configuración de origen de datos*.

**Crear la conexión desde cero (alternativa):** Power BI Desktop → *Obtener datos → Analysis Services* → Servidor `localhost`, Base de datos `PubsOLAP`, modo **Conectar en vivo** → elegir el modelo `Model` (o las perspectivas *Ventas* / *Autores*) y armar los visuales de la tabla anterior.

### Valores de referencia (datos originales de Pubs)

Calculados con SQL sobre `pubs` para comparar con el modelo después de procesarlo (consultas DAX equivalentes en `Files/SQL_Scripts/4_OLAP/02_PubsOLAP-Consultas-DAX.dax`):

| Medida | Valor esperado |
|---|---|
| Cantidad Total / Monto Ventas | 493 / $6,676.90 |
| Órdenes / Líneas de Venta / Títulos Vendidos / Tiendas con Ventas | 16 / 21 / 16 / 6 |
| Monto Ventas por año | 1992: $1,376.80 · 1993: $3,698.05 · 1994: $1,602.05 |
| Por condición de pago | Net 30: $3,657.80 · Net 60: $1,848.45 · ON invoice: $1,170.65 |
| Por tamaño de venta (cantidad / monto) | Pequeña: 38 / $642.10 · Mediana: 255 / $3,270.90 · Grande: 200 / $2,763.90 |
| Tienda con más ventas | Barnum's: $1,821.25 |
| Monto Ventas Autor (top) | Sylvia Panteley $838.00 · Albert Ringer $766.30 · Cheryl Carson $688.50. **Total ponderado = $6,676.90** (igual al total real) |

## Cómo desplegar

**Opción A: Visual Studio**
1. Abrir `PubsBI.slnx`.
2. Clic derecho en `PubsOLTP` → **Publish** sobre la base `pubs` restaurada desde `Pubs.bak`.
3. Clic derecho en `PubsDW` → **Publish** a una base nueva, por ejemplo `PubsDW`. El post-deployment carga `DimDate` y `PackageConfig`. No se cargan datos de negocio, eso lo hace el ETL.
4. En `PubsETL`, revisar en cada paquete que los Connection Managers apunten al servidor correcto. Si no tienen instalado el *Microsoft OLE DB Driver for SQL Server*, deben elegir otro proveedor de la lista.
5. Probar un paquete con clic derecho → **Execute Package**, en orden: DimStore, DimTitle, DimAuthor, BridgeTitleAuthor y FactSales.
6. En SSMS, crear el catálogo: **Integration Services Catalogs → Create Catalog** (habilitar CLR y asignar contraseña) y una carpeta `Pubs`.
7. Clic derecho en `PubsETL` → **Deploy** a `localhost`, ruta `/SSISDB/Pubs/PubsETL`.
8. Ejecutar `Files/SQL_Scripts/3_JOB/PubsETL-Job.sql` y verificar que **SQL Server Agent** esté iniciado.
9. Instalar **Analysis Services en modo Tabular** (setup de SQL Server → *Add features* → Analysis Services, *Tabular Mode*) y, en Visual Studio, la extensión **Microsoft Analysis Services Projects**.
10. Ejecutar `Files/SQL_Scripts/4_OLAP/01_PubsOLAP-Permisos.sql` en el motor relacional (permiso de lectura para la cuenta de servicio de Analysis Services). Abrir `PubsOLAP.bim` → menú **Extensions → Model → Process → Process All** (o **Model → Process All**).
11. Clic derecho en `PubsOLAP` → **Deploy** (servidor `localhost`, base `PubsOLAP`). Para refrescar los datos después de nuevas cargas del ETL: en SSMS, conectarse a Analysis Services → clic derecho en `PubsOLAP` → **Process Database**.
12. Consultar el modelo: en SSMS con las consultas de `02_PubsOLAP-Consultas-DAX.dax`, en Excel (*Datos → Obtener datos → Desde Analysis Services*) o abriendo el dashboard `PubsDashboard/PubsDashboard.pbip` en Power BI Desktop (conexión en vivo a `localhost` / `PubsOLAP`).

**Opción B: SSMS (scripts)**
1. `Files/SQL_Scripts/1_OLTP/01_Pubs-GetChangesByRowVersion.sql` (sobre `pubs`, que ya debe tener las columnas `RowVersion`).
2. `Files/SQL_Scripts/2_DW/01_PubsDW-Schema.sql` → `02_Populate_DimDate.sql` → `03_Patch_DimDate.sql` → `04_Populate_PackageConfig.sql`.
3. Desplegar `PubsETL` (pasos 6 y 7 de la opción A) y ejecutar `Files/SQL_Scripts/3_JOB/PubsETL-Job.sql`.
4. Procesar y desplegar `PubsOLAP` desde Visual Studio (pasos 9 a 11 de la opción A).

> Para volver a cargar todo desde cero: vaciar las tablas del DW (primero `FactSales` y `BridgeTitleAuthor`, después las dimensiones) y poner `UPDATE dbo.PackageConfig SET LastRowVersion = 0`.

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
