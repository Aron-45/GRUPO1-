
USE BD_DIRESA_LA_LIBERTAD;
GO

-- 1. Mostrar las columnas de DAT_CRED_Validado
SELECT
    COLUMN_NAME AS NombreColumna,
    DATA_TYPE AS TipoDato,
    IS_NULLABLE AS PermiteNulos
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME = 'DAT_CRED_Validado'
ORDER BY ORDINAL_POSITION;

-- 2. Ver cinco registros de ejemplo
SELECT TOP (5) *
FROM dbo.DAT_CRED_Validado;

-- 3. Comprobar la cantidad de registros
SELECT COUNT(*) AS TotalRegistros
FROM dbo.DAT_CRED_Validado;


-- ============================================
-- PASO 5: DATA WAREHOUSE DIRESA LA LIBERTAD
-- METODOLOGIA: RALPH KIMBALL
-- MODELO: ESTRELLA
-- ============================================

-- 1. CREAR BASE DE DATOS
USE master;
GO

IF DB_ID('DW_DIRESA_LA_LIBERTAD') IS NULL
BEGIN
    CREATE DATABASE DW_DIRESA_LA_LIBERTAD;
END;
GO

USE DW_DIRESA_LA_LIBERTAD;
GO

-- ============================================
-- 2. DIMENSION TIEMPO
-- ============================================

CREATE TABLE dbo.Dim_Tiempo
(
    TiempoKey INT IDENTITY(1,1) PRIMARY KEY,
    Anio INT NOT NULL,
    NroMes INT NOT NULL,
    NombreMes NVARCHAR(20) NOT NULL,
    Trimestre INT NOT NULL,

    CONSTRAINT UQ_Dim_Tiempo
        UNIQUE (Anio, NroMes),

    CONSTRAINT CK_Dim_Tiempo_Mes
        CHECK (NroMes BETWEEN 1 AND 12)
);
GO

-- ============================================
-- 3. DIMENSION UBICACION
-- ============================================

CREATE TABLE dbo.Dim_Ubicacion
(
    UbicacionKey INT IDENTITY(1,1) PRIMARY KEY,
    UBIGEO VARCHAR(6) NOT NULL,
    Departamento NVARCHAR(150) NOT NULL,
    Provincia NVARCHAR(150) NOT NULL,
    Distrito NVARCHAR(150) NOT NULL,

    CONSTRAINT UQ_Dim_Ubicacion
        UNIQUE (UBIGEO)
);
GO

-- ============================================
-- 4. DIMENSION EDAD
-- ============================================

CREATE TABLE dbo.Dim_Edad
(
    EdadKey INT IDENTITY(1,1) PRIMARY KEY,
    GrupoEdadCred NVARCHAR(150) NOT NULL,

    CONSTRAINT UQ_Dim_Edad
        UNIQUE (GrupoEdadCred)
);
GO

-- ============================================
-- 5. DIMENSION SEXO
-- ============================================

CREATE TABLE dbo.Dim_Sexo
(
    SexoKey INT IDENTITY(1,1) PRIMARY KEY,
    Sexo NVARCHAR(50) NOT NULL,

    CONSTRAINT UQ_Dim_Sexo
        UNIQUE (Sexo)
);
GO

-- ============================================
-- 6. DIMENSION CONTROL
-- ============================================

CREATE TABLE dbo.Dim_Control
(
    ControlKey INT IDENTITY(1,1) PRIMARY KEY,
    NumControles INT NOT NULL,

    CONSTRAINT UQ_Dim_Control
        UNIQUE (NumControles)
);
GO

-- ============================================
-- 7. TABLA DE HECHOS
-- ============================================

CREATE TABLE dbo.Fact_CRED
(
    FactKey BIGINT IDENTITY(1,1) PRIMARY KEY,

    IdCREDOrigen INT NOT NULL,

    TiempoKey INT NOT NULL,
    UbicacionKey INT NOT NULL,
    EdadKey INT NOT NULL,
    SexoKey INT NOT NULL,
    ControlKey INT NOT NULL,

    Casos BIGINT NOT NULL,

    FechaCarga DATETIME2(3)
        NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT UQ_Fact_CRED_Origen
        UNIQUE (IdCREDOrigen),

    CONSTRAINT FK_Fact_Tiempo
        FOREIGN KEY (TiempoKey)
        REFERENCES dbo.Dim_Tiempo(TiempoKey),

    CONSTRAINT FK_Fact_Ubicacion
        FOREIGN KEY (UbicacionKey)
        REFERENCES dbo.Dim_Ubicacion(UbicacionKey),

    CONSTRAINT FK_Fact_Edad
        FOREIGN KEY (EdadKey)
        REFERENCES dbo.Dim_Edad(EdadKey),

    CONSTRAINT FK_Fact_Sexo
        FOREIGN KEY (SexoKey)
        REFERENCES dbo.Dim_Sexo(SexoKey),

    CONSTRAINT FK_Fact_Control
        FOREIGN KEY (ControlKey)
        REFERENCES dbo.Dim_Control(ControlKey)
);
GO

-- ============================================
-- 8. INDICES PARA CONSULTAS ANALITICAS
-- ============================================

CREATE INDEX IX_Fact_CRED_Tiempo
ON dbo.Fact_CRED(TiempoKey);
GO

CREATE INDEX IX_Fact_CRED_Ubicacion
ON dbo.Fact_CRED(UbicacionKey);
GO

-- ============================================
-- 9. VERIFICAR TABLAS CREADAS
-- ============================================

SELECT
    TABLE_NAME AS TablaCreada
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;
GO


SELECT
    @@SERVERNAME AS NombreServidor,
    SERVERPROPERTY('InstanceName') AS NombreInstancia,
    DB_NAME() AS BaseActual;



-- ==========================================
-- 1. TABLA INTERMEDIA DEL ETL
-- ==========================================

IF OBJECT_ID('dbo.ETL_CRED_Stage', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ETL_CRED_Stage
    (
        IdCRED INT NOT NULL PRIMARY KEY,
        Anio INT NOT NULL,
        NroMes INT NOT NULL,
        UBIGEO VARCHAR(6) NOT NULL,
        Departamento NVARCHAR(150) NOT NULL,
        Provincia NVARCHAR(150) NOT NULL,
        Distrito NVARCHAR(150) NOT NULL,
        GrupoEdadCred NVARCHAR(150) NOT NULL,
        Sexo NVARCHAR(50) NOT NULL,
        NumControles INT NOT NULL,
        Casos BIGINT NOT NULL,
        NombreMes NVARCHAR(20) NOT NULL,
        Trimestre INT NOT NULL
    );
END;
GO

-- ==========================================
-- 2. TABLA DE LOG DE EJECUCION
-- ==========================================

IF OBJECT_ID('dbo.Log_ETL', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Log_ETL
    (
        IdLog INT IDENTITY(1,1) PRIMARY KEY,
        FechaInicio DATETIME2(3) NOT NULL,
        FechaFin DATETIME2(3) NULL,
        RegistrosExtraidos INT NOT NULL DEFAULT 0,
        RegistrosCargados INT NOT NULL DEFAULT 0,
        Estado NVARCHAR(30) NOT NULL,
        Descripcion NVARCHAR(1000) NULL
    );
END;
GO

-- ==========================================
-- 3. VERIFICAR LAS TABLAS
-- ==========================================

SELECT
    TABLE_NAME AS TablaCreada
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME IN ('ETL_CRED_Stage', 'Log_ETL')
ORDER BY TABLE_NAME;
GO



USE DW_DIRESA_LA_LIBERTAD;
GO

-- Verificar registros cargados
SELECT COUNT(*) AS TotalStage
FROM dbo.ETL_CRED_Stage;

-- Revisar cinco registros
SELECT TOP (5) *
FROM dbo.ETL_CRED_Stage
ORDER BY IdCRED;

-- Revisar el historial de ejecuciones
SELECT TOP (10) *
FROM dbo.Log_ETL
ORDER BY IdLog DESC;




-- ============================================
-- 1. COMPROBAR DUPLICADOS POR IdCRED
-- ============================================

SELECT
    COUNT(*) AS TotalRegistros,
    COUNT(DISTINCT IdCRED) AS IdentificadoresUnicos
FROM dbo.ETL_CRED_Stage;


-- ============================================
-- 2. REVISAR CONFLICTOS DE UBIGEO
-- ============================================

SELECT
    UBIGEO,
    COUNT(DISTINCT CONCAT(
        Departamento, '|',
        Provincia, '|',
        Distrito
    )) AS CantidadUbicaciones
FROM dbo.ETL_CRED_Stage
GROUP BY UBIGEO
HAVING COUNT(DISTINCT CONCAT(
    Departamento, '|',
    Provincia, '|',
    Distrito
)) > 1
ORDER BY CantidadUbicaciones DESC, UBIGEO;


-- ============================================
-- 3. COMPROBAR VALORES PARA DIMENSIONES
-- ============================================

SELECT
    COUNT(DISTINCT CONCAT(
        Anio, '-', NroMes
    )) AS Periodos,
    COUNT(DISTINCT UBIGEO) AS Ubicaciones,
    COUNT(DISTINCT GrupoEdadCred) AS GruposEdad,
    COUNT(DISTINCT Sexo) AS TiposSexo,
    COUNT(DISTINCT NumControles) AS TiposControl
FROM dbo.ETL_CRED_Stage;


-- ============================================
-- 4. REVISAR LOS VALORES DE SEXO
-- ============================================

SELECT
    Sexo,
    COUNT(*) AS TotalRegistros
FROM dbo.ETL_CRED_Stage
GROUP BY Sexo
ORDER BY Sexo;


-- ============================================
-- 5. COMPROBAR CASOS NEGATIVOS
-- ============================================

SELECT
    COUNT(*) AS CasosNegativos
FROM dbo.ETL_CRED_Stage
WHERE Casos < 0;



-- 1. Identificar las descripciones diferentes
-- asociadas al UBIGEO 120135

SELECT
    UBIGEO,
    Departamento,
    Provincia,
    Distrito,
    COUNT(*) AS CantidadRegistros,
    SUM(Casos) AS TotalCasos
FROM dbo.ETL_CRED_Stage
WHERE UBIGEO = '120135'
GROUP BY
    UBIGEO,
    Departamento,
    Provincia,
    Distrito
ORDER BY CantidadRegistros DESC;


-- 2. Mostrar ejemplos del conflicto

SELECT TOP (10)
    IdCRED,
    Anio,
    NroMes,
    UBIGEO,
    Departamento,
    Provincia,
    Distrito,
    Casos
FROM dbo.ETL_CRED_Stage
WHERE UBIGEO = '120135'
ORDER BY IdCRED;



-- 1. CREAR TABLA DE REGISTRO DE CORRECCIONES

IF OBJECT_ID('dbo.ETL_Correcciones', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ETL_Correcciones
    (
        IdCorreccion INT IDENTITY(1,1) PRIMARY KEY,
        IdCRED INT NOT NULL,
        UBIGEO VARCHAR(6) NOT NULL,
        ProvinciaAnterior NVARCHAR(150) NOT NULL,
        ProvinciaNueva NVARCHAR(150) NOT NULL,
        Motivo NVARCHAR(500) NOT NULL,
        FechaCorreccion DATETIME2(3)
            NOT NULL DEFAULT SYSDATETIME()
    );
END;
GO

-- 2. APLICAR CORRECCION CONTROLADA

SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @Cantidad INT;

    SELECT @Cantidad = COUNT(*)
    FROM dbo.ETL_CRED_Stage
    WHERE UBIGEO = '120135'
      AND Departamento = 'JUNIN'
      AND Provincia = 'CONCEPCION'
      AND Distrito = 'SANTO DOMINGO DE ACOBAMBA';

    -- Solo aplicamos esta correccion si coinciden
    -- exactamente los 3 registros identificados.
    IF @Cantidad NOT IN (0, 3)
        THROW 50001,
            'Cantidad inesperada de registros; revisar.',
            1;

    IF @Cantidad = 3
    BEGIN
        INSERT INTO dbo.ETL_Correcciones
        (
            IdCRED, UBIGEO,
            ProvinciaAnterior, ProvinciaNueva, Motivo
        )
        SELECT
            IdCRED,
            UBIGEO,
            Provincia,
            'HUANCAYO',
            'Normalizacion territorial del UBIGEO 120135'
        FROM dbo.ETL_CRED_Stage
        WHERE UBIGEO = '120135'
          AND Departamento = 'JUNIN'
          AND Provincia = 'CONCEPCION'
          AND Distrito = 'SANTO DOMINGO DE ACOBAMBA';

        UPDATE dbo.ETL_CRED_Stage
        SET Provincia = 'HUANCAYO'
        WHERE UBIGEO = '120135'
          AND Departamento = 'JUNIN'
          AND Provincia = 'CONCEPCION'
          AND Distrito = 'SANTO DOMINGO DE ACOBAMBA';
    END;

    COMMIT TRANSACTION;

    SELECT @Cantidad AS RegistrosIdentificados;

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO

-- 3. COMPROBAR RESULTADO

SELECT
    UBIGEO,
    Departamento,
    Provincia,
    Distrito,
    COUNT(*) AS CantidadRegistros,
    SUM(Casos) AS TotalCasos
FROM dbo.ETL_CRED_Stage
WHERE UBIGEO = '120135'
GROUP BY
    UBIGEO, Departamento, Provincia, Distrito;

-- 4. COMPROBAR AUDITORIA DE CORRECCIONES

SELECT *
FROM dbo.ETL_Correcciones
ORDER BY IdCorreccion DESC;

-- 5. COMPROBAR QUE SE CONSERVAN LOS REGISTROS

SELECT COUNT(*) AS TotalStage
FROM dbo.ETL_CRED_Stage;



SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    -- =======================================
    -- 1. DIMENSION TIEMPO
    -- =======================================

    INSERT INTO dbo.Dim_Tiempo
    (
        Anio,
        NroMes,
        NombreMes,
        Trimestre
    )
    SELECT DISTINCT
        s.Anio,
        s.NroMes,
        s.NombreMes,
        s.Trimestre
    FROM dbo.ETL_CRED_Stage s
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.Dim_Tiempo d
        WHERE d.Anio = s.Anio
          AND d.NroMes = s.NroMes
    );

    -- =======================================
    -- 2. DIMENSION UBICACION
    -- =======================================

    -- Comprobar que cada UBIGEO tenga una
    -- sola descripcion territorial.

    IF EXISTS
    (
        SELECT 1
        FROM dbo.ETL_CRED_Stage
        GROUP BY UBIGEO
        HAVING COUNT(DISTINCT CONCAT(
            Departamento, '|',
            Provincia, '|',
            Distrito
        )) > 1
    )
    BEGIN
        THROW 50001,
            'Existen conflictos de UBIGEO pendientes.',
            1;
    END;

    INSERT INTO dbo.Dim_Ubicacion
    (
        UBIGEO,
        Departamento,
        Provincia,
        Distrito
    )
    SELECT DISTINCT
        s.UBIGEO,
        s.Departamento,
        s.Provincia,
        s.Distrito
    FROM dbo.ETL_CRED_Stage s
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.Dim_Ubicacion d
        WHERE d.UBIGEO = s.UBIGEO
    );

    -- =======================================
    -- 3. DIMENSION EDAD
    -- =======================================

    INSERT INTO dbo.Dim_Edad
    (
        GrupoEdadCred
    )
    SELECT DISTINCT
        s.GrupoEdadCred
    FROM dbo.ETL_CRED_Stage s
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.Dim_Edad d
        WHERE d.GrupoEdadCred = s.GrupoEdadCred
    );

    -- =======================================
    -- 4. DIMENSION SEXO
    -- =======================================

    INSERT INTO dbo.Dim_Sexo
    (
        Sexo
    )
    SELECT DISTINCT
        s.Sexo
    FROM dbo.ETL_CRED_Stage s
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.Dim_Sexo d
        WHERE d.Sexo = s.Sexo
    );

    -- =======================================
    -- 5. DIMENSION CONTROL
    -- =======================================

    INSERT INTO dbo.Dim_Control
    (
        NumControles
    )
    SELECT DISTINCT
        s.NumControles
    FROM dbo.ETL_CRED_Stage s
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.Dim_Control d
        WHERE d.NumControles = s.NumControles
    );

    COMMIT TRANSACTION;

    PRINT 'DIMENSIONES CARGADAS CORRECTAMENTE';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- =======================================
-- 6. VERIFICAR CANTIDAD DE REGISTROS
-- =======================================

SELECT 'Dim_Tiempo' AS Dimension,
       COUNT(*) AS Registros
FROM dbo.Dim_Tiempo

UNION ALL

SELECT 'Dim_Ubicacion',
       COUNT(*)
FROM dbo.Dim_Ubicacion

UNION ALL

SELECT 'Dim_Edad',
       COUNT(*)
FROM dbo.Dim_Edad

UNION ALL

SELECT 'Dim_Sexo',
       COUNT(*)
FROM dbo.Dim_Sexo

UNION ALL

SELECT 'Dim_Control',
       COUNT(*)
FROM dbo.Dim_Control;
GO




SET XACT_ABORT ON;
GO

DECLARE @FechaInicio DATETIME2(3) = SYSDATETIME();
DECLARE @TotalStage INT;
DECLARE @Insertados INT = 0;

BEGIN TRY
    BEGIN TRANSACTION;

    -- =======================================
    -- 1. COMPROBAR TABLA STAGING
    -- =======================================

    SELECT @TotalStage = COUNT(*)
    FROM dbo.ETL_CRED_Stage;

    IF @TotalStage = 0
        THROW 50001,
            'La tabla staging esta vacia.',
            1;

    -- =======================================
    -- 2. VERIFICAR RELACIONES DIMENSIONALES
    -- =======================================

    IF EXISTS
    (
        SELECT 1
        FROM dbo.ETL_CRED_Stage s

        LEFT JOIN dbo.Dim_Tiempo t
            ON t.Anio = s.Anio
           AND t.NroMes = s.NroMes

        LEFT JOIN dbo.Dim_Ubicacion u
            ON u.UBIGEO = s.UBIGEO
           AND u.Departamento = s.Departamento
           AND u.Provincia = s.Provincia
           AND u.Distrito = s.Distrito

        LEFT JOIN dbo.Dim_Edad e
            ON e.GrupoEdadCred = s.GrupoEdadCred

        LEFT JOIN dbo.Dim_Sexo x
            ON x.Sexo = s.Sexo

        LEFT JOIN dbo.Dim_Control c
            ON c.NumControles = s.NumControles

        WHERE t.TiempoKey IS NULL
           OR u.UbicacionKey IS NULL
           OR e.EdadKey IS NULL
           OR x.SexoKey IS NULL
           OR c.ControlKey IS NULL
    )
    BEGIN
        THROW 50002,
            'Existen registros sin dimensiones validas.',
            1;
    END;

    -- =======================================
    -- 3. CARGAR TABLA DE HECHOS
    -- =======================================

    INSERT INTO dbo.Fact_CRED
    (
        IdCREDOrigen,
        TiempoKey,
        UbicacionKey,
        EdadKey,
        SexoKey,
        ControlKey,
        Casos
    )

    SELECT
        s.IdCRED,
        t.TiempoKey,
        u.UbicacionKey,
        e.EdadKey,
        x.SexoKey,
        c.ControlKey,
        s.Casos

    FROM dbo.ETL_CRED_Stage s

    INNER JOIN dbo.Dim_Tiempo t
        ON t.Anio = s.Anio
       AND t.NroMes = s.NroMes

    INNER JOIN dbo.Dim_Ubicacion u
        ON u.UBIGEO = s.UBIGEO
       AND u.Departamento = s.Departamento
       AND u.Provincia = s.Provincia
       AND u.Distrito = s.Distrito

    INNER JOIN dbo.Dim_Edad e
        ON e.GrupoEdadCred = s.GrupoEdadCred

    INNER JOIN dbo.Dim_Sexo x
        ON x.Sexo = s.Sexo

    INNER JOIN dbo.Dim_Control c
        ON c.NumControles = s.NumControles

    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.Fact_CRED f
        WHERE f.IdCREDOrigen = s.IdCRED
    );

    SET @Insertados = @@ROWCOUNT;

    -- =======================================
    -- 4. VERIFICAR INTEGRIDAD DE CARGA
    -- =======================================

    IF
    (
        SELECT COUNT(*)
        FROM dbo.Fact_CRED
    ) <> @TotalStage
    BEGIN
        THROW 50003,
            'Cantidad de hechos distinta a staging.',
            1;
    END;

    IF
    (
        SELECT SUM(Casos)
        FROM dbo.Fact_CRED
    ) <>
    (
        SELECT SUM(Casos)
        FROM dbo.ETL_CRED_Stage
    )
    BEGIN
        THROW 50004,
            'La suma de casos no coincide.',
            1;
    END;

    -- =======================================
    -- 5. REGISTRAR EJECUCION EN LOG
    -- =======================================

    INSERT INTO dbo.Log_ETL
    (
        FechaInicio,
        FechaFin,
        RegistrosExtraidos,
        RegistrosCargados,
        Estado,
        Descripcion
    )
    VALUES
    (
        @FechaInicio,
        SYSDATETIME(),
        @TotalStage,
        @Insertados,
        'DW_COMPLETADA',
        'Carga de dimensiones y hechos verificada'
    );

    COMMIT TRANSACTION;

    PRINT 'CARGA DE FACT_CRED FINALIZADA';

    SELECT
        @TotalStage AS RegistrosStaging,
        @Insertados AS NuevosHechosInsertados,
        (SELECT COUNT(*)
         FROM dbo.Fact_CRED) AS TotalHechos;
		 
END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    DECLARE @Error NVARCHAR(1000) = ERROR_MESSAGE();

    INSERT INTO dbo.Log_ETL
    (
        FechaInicio,
        FechaFin,
        RegistrosExtraidos,
        RegistrosCargados,
        Estado,
        Descripcion
    )
    VALUES
    (
        @FechaInicio,
        SYSDATETIME(),
        ISNULL(@TotalStage, 0),
        0,
        'ERROR',
        @Error
    );

    THROW;

END CATCH;
GO



USE DW_DIRESA_LA_LIBERTAD;
GO

-- 1. Cantidad total de hechos
SELECT COUNT(*) AS TotalHechos
FROM dbo.Fact_CRED;

-- 2. Comparar la cantidad de casos
SELECT
    (SELECT SUM(Casos)
     FROM dbo.ETL_CRED_Stage) AS CasosStaging,

    (SELECT SUM(Casos)
     FROM dbo.Fact_CRED) AS CasosDW;

-- 3. Revisar registros de la tabla de hechos
SELECT TOP (5) *
FROM dbo.Fact_CRED
ORDER BY IdCREDOrigen;

-- 4. Revisar historial ETL
SELECT TOP (5) *
FROM dbo.Log_ETL
ORDER BY IdLog DESC;




SELECT TOP (15)
    u.Departamento,
    SUM(f.Casos) AS TotalCasos
FROM dbo.Fact_CRED f
INNER JOIN dbo.Dim_Ubicacion u
    ON f.UbicacionKey = u.UbicacionKey
GROUP BY u.Departamento
ORDER BY TotalCasos DESC;



SELECT
    t.Anio,
    t.NroMes,
    t.NombreMes,
    SUM(f.Casos) AS TotalCasos
FROM dbo.Fact_CRED f
INNER JOIN dbo.Dim_Tiempo t
    ON f.TiempoKey = t.TiempoKey
INNER JOIN dbo.Dim_Ubicacion u
    ON f.UbicacionKey = u.UbicacionKey
WHERE u.Departamento = 'LA LIBERTAD'
GROUP BY t.Anio, t.NroMes, t.NombreMes
ORDER BY t.Anio, t.NroMes;



SELECT
    e.GrupoEdadCred,
    s.Sexo,
    SUM(f.Casos) AS TotalCasos
FROM dbo.Fact_CRED f
INNER JOIN dbo.Dim_Edad e
    ON f.EdadKey = e.EdadKey
INNER JOIN dbo.Dim_Sexo s
    ON f.SexoKey = s.SexoKey
INNER JOIN dbo.Dim_Ubicacion u
    ON f.UbicacionKey = u.UbicacionKey
WHERE u.Departamento = 'LA LIBERTAD'
GROUP BY e.GrupoEdadCred, s.Sexo
ORDER BY e.GrupoEdadCred, s.Sexo;



SELECT TOP (10)
    IdLog,
    FechaInicio,
    FechaFin,
    RegistrosExtraidos,
    RegistrosCargados,
    Estado,
    Descripcion
FROM dbo.Log_ETL
ORDER BY IdLog DESC;



CREATE OR ALTER PROCEDURE dbo.sp_CargarModeloEstrella
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Inicio DATETIME2(3) = SYSDATETIME();
    DECLARE @TotalStage INT = 0;
    DECLARE @Insertados INT = 0;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- 1. Normalización territorial automática.
        -- La corrección se registra con los valores
        -- anteriores y nuevos.

        UPDATE dbo.ETL_CRED_Stage
        SET Provincia = 'HUANCAYO'
        OUTPUT
            inserted.IdCRED,
            inserted.UBIGEO,
            deleted.Provincia,
            inserted.Provincia,
            'Normalizacion territorial del UBIGEO 120135'
        INTO dbo.ETL_Correcciones
        (
            IdCRED,
            UBIGEO,
            ProvinciaAnterior,
            ProvinciaNueva,
            Motivo
        )
        WHERE UBIGEO = '120135'
          AND Departamento = 'JUNIN'
          AND Provincia = 'CONCEPCION'
          AND Distrito = 'SANTO DOMINGO DE ACOBAMBA';

        SELECT @TotalStage = COUNT(*)
        FROM dbo.ETL_CRED_Stage;

        IF @TotalStage = 0
            THROW 50001, 'Staging esta vacia.', 1;

        -- 2. Validación de UBIGEO

        IF EXISTS (
            SELECT 1
            FROM dbo.ETL_CRED_Stage
            GROUP BY UBIGEO
            HAVING COUNT(DISTINCT CONCAT(
                Departamento, '|', Provincia, '|', Distrito
            )) > 1
        )
            THROW 50002,
                'Hay conflictos territoriales pendientes.', 1;

        -- 3. Dimensión tiempo

        INSERT INTO dbo.Dim_Tiempo
            (Anio, NroMes, NombreMes, Trimestre)
        SELECT DISTINCT
            s.Anio, s.NroMes, s.NombreMes, s.Trimestre
        FROM dbo.ETL_CRED_Stage s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.Dim_Tiempo d
            WHERE d.Anio = s.Anio
              AND d.NroMes = s.NroMes
        );

        -- 4. Dimensión ubicación

        INSERT INTO dbo.Dim_Ubicacion
            (UBIGEO, Departamento, Provincia, Distrito)
        SELECT DISTINCT
            s.UBIGEO, s.Departamento, s.Provincia, s.Distrito
        FROM dbo.ETL_CRED_Stage s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.Dim_Ubicacion d
            WHERE d.UBIGEO = s.UBIGEO
        );

        -- 5. Dimensión edad

        INSERT INTO dbo.Dim_Edad (GrupoEdadCred)
        SELECT DISTINCT s.GrupoEdadCred
        FROM dbo.ETL_CRED_Stage s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.Dim_Edad d
            WHERE d.GrupoEdadCred = s.GrupoEdadCred
        );

        -- 6. Dimensión sexo

        INSERT INTO dbo.Dim_Sexo (Sexo)
        SELECT DISTINCT s.Sexo
        FROM dbo.ETL_CRED_Stage s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.Dim_Sexo d
            WHERE d.Sexo = s.Sexo
        );

        -- 7. Dimensión control

        INSERT INTO dbo.Dim_Control (NumControles)
        SELECT DISTINCT s.NumControles
        FROM dbo.ETL_CRED_Stage s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.Dim_Control d
            WHERE d.NumControles = s.NumControles
        );

        -- 8. Verificar relaciones completas

        IF EXISTS (
            SELECT 1
            FROM dbo.ETL_CRED_Stage s
            LEFT JOIN dbo.Dim_Tiempo t
              ON t.Anio = s.Anio AND t.NroMes = s.NroMes
            LEFT JOIN dbo.Dim_Ubicacion u
              ON u.UBIGEO = s.UBIGEO
              AND u.Departamento = s.Departamento
              AND u.Provincia = s.Provincia
              AND u.Distrito = s.Distrito
            LEFT JOIN dbo.Dim_Edad e
              ON e.GrupoEdadCred = s.GrupoEdadCred
            LEFT JOIN dbo.Dim_Sexo x
              ON x.Sexo = s.Sexo
            LEFT JOIN dbo.Dim_Control c
              ON c.NumControles = s.NumControles
            WHERE t.TiempoKey IS NULL
               OR u.UbicacionKey IS NULL
               OR e.EdadKey IS NULL
               OR x.SexoKey IS NULL
               OR c.ControlKey IS NULL
        )
            THROW 50003,
                'Faltan relaciones dimensionales.', 1;

        -- 9. Insertar hechos nuevos

        INSERT INTO dbo.Fact_CRED
        (
            IdCREDOrigen,
            TiempoKey,
            UbicacionKey,
            EdadKey,
            SexoKey,
            ControlKey,
            Casos
        )
        SELECT
            s.IdCRED,
            t.TiempoKey,
            u.UbicacionKey,
            e.EdadKey,
            x.SexoKey,
            c.ControlKey,
            s.Casos
        FROM dbo.ETL_CRED_Stage s
        INNER JOIN dbo.Dim_Tiempo t
          ON t.Anio = s.Anio AND t.NroMes = s.NroMes
        INNER JOIN dbo.Dim_Ubicacion u
          ON u.UBIGEO = s.UBIGEO
          AND u.Departamento = s.Departamento
          AND u.Provincia = s.Provincia
          AND u.Distrito = s.Distrito
        INNER JOIN dbo.Dim_Edad e
          ON e.GrupoEdadCred = s.GrupoEdadCred
        INNER JOIN dbo.Dim_Sexo x
          ON x.Sexo = s.Sexo
        INNER JOIN dbo.Dim_Control c
          ON c.NumControles = s.NumControles
        WHERE NOT EXISTS (
            SELECT 1
            FROM dbo.Fact_CRED f
            WHERE f.IdCREDOrigen = s.IdCRED
        );

        SET @Insertados = @@ROWCOUNT;

        -- 10. Verificar cantidades y casos

        IF (SELECT COUNT(*) FROM dbo.Fact_CRED)
           <> @TotalStage
            THROW 50004,
                'No coincide la cantidad de hechos.', 1;

        IF (SELECT SUM(Casos) FROM dbo.Fact_CRED)
           <> (SELECT SUM(Casos) FROM dbo.ETL_CRED_Stage)
            THROW 50005,
                'No coincide la suma de casos.', 1;

        -- 11. Registrar ejecución

        INSERT INTO dbo.Log_ETL
        (
            FechaInicio, FechaFin,
            RegistrosExtraidos, RegistrosCargados,
            Estado, Descripcion
        )
        VALUES
        (
            @Inicio, SYSDATETIME(),
            @TotalStage, @Insertados,
            'DW_COMPLETADA',
            'Carga automatizada del modelo estrella'
        );

        COMMIT TRANSACTION;

        SELECT
            @TotalStage AS RegistrosStage,
            @Insertados AS NuevosHechos,
            (SELECT COUNT(*) FROM dbo.Fact_CRED)
                AS TotalHechos;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        INSERT INTO dbo.Log_ETL
        (
            FechaInicio, FechaFin,
            RegistrosExtraidos, RegistrosCargados,
            Estado, Descripcion
        )
        VALUES
        (
            @Inicio, SYSDATETIME(),
            @TotalStage, 0,
            'ERROR', ERROR_MESSAGE()
        );

        THROW;
    END CATCH;
END;
GO

PRINT 'PROCEDIMIENTO CREADO CORRECTAMENTE';



USE DW_DIRESA_LA_LIBERTAD;
GO

EXEC dbo.sp_CargarModeloEstrella;
GO

SELECT TOP (3)
    IdLog,
    Estado,
    RegistrosCargados,
    Descripcion
FROM dbo.Log_ETL
ORDER BY IdLog DESC;

