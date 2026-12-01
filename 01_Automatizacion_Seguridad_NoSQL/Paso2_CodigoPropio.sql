--INSERTACION DE DATOS
IF DB_ID(N'BD_DIRESA_LA_LIBERTAD') IS NULL
BEGIN
    CREATE DATABASE BD_DIRESA_LA_LIBERTAD;
END;
GO

USE BD_DIRESA_LA_LIBERTAD;
GO

SELECT DB_NAME() AS BaseDatosActual;

CREATE TABLE dbo.stg_IPRESS
(
    [Institución] NVARCHAR(MAX) NULL,
    [Código_Único] NVARCHAR(MAX) NULL,
    [Nombre_del_establecimiento] NVARCHAR(MAX) NULL,
    [Clasificación] NVARCHAR(MAX) NULL,
    [Tipo] NVARCHAR(MAX) NULL,
    [Departamento] NVARCHAR(MAX) NULL,
    [Provincia] NVARCHAR(MAX) NULL,
    [Distrito] NVARCHAR(MAX) NULL,
    [UBIGEO] NVARCHAR(MAX) NULL,
    [Dirección] NVARCHAR(MAX) NULL,
    [Código_DISA] NVARCHAR(MAX) NULL,
    [Código_Red] NVARCHAR(MAX) NULL,
    [Código_Microrred] NVARCHAR(MAX) NULL,
    [DISA] NVARCHAR(MAX) NULL,
    [Red] NVARCHAR(MAX) NULL,
    [Microrred] NVARCHAR(MAX) NULL,
    [Código_UE] NVARCHAR(MAX) NULL,
    [Unidad_Ejecutora] NVARCHAR(MAX) NULL,
    [Categoría] NVARCHAR(MAX) NULL,
    [Teléfono] NVARCHAR(MAX) NULL,
    [Tipo_Doc_Categorización] NVARCHAR(MAX) NULL,
    [Nro_Doc_Categorización] NVARCHAR(MAX) NULL,
    [Horario] NVARCHAR(MAX) NULL,
    [Inicio_de_Actividad] NVARCHAR(MAX) NULL,
    [Director_Médico_y_o_Responsable_de_la_Atención_de_Salud] NVARCHAR(MAX) NULL,
    [Estado] NVARCHAR(MAX) NULL,
    [Situación] NVARCHAR(MAX) NULL,
    [Condición] NVARCHAR(MAX) NULL,
    [Inspección] NVARCHAR(MAX) NULL,
    [NORTE] NVARCHAR(MAX) NULL,
    [ESTE] NVARCHAR(MAX) NULL,
    [COTA] NVARCHAR(MAX) NULL,
    [CAMAS] NVARCHAR(MAX) NULL
);
GO

SELECT COUNT(*) AS TotalRegistros
FROM dbo.stg_IPRESS;

SELECT
    @@SERVERNAME AS NombreServidor,
    SERVERPROPERTY('InstanceName') AS NombreInstancia,
    SYSTEM_USER AS UsuarioConexion,
    DB_NAME() AS BaseDatosActual;

SELECT COUNT(*) AS TotalRegistros
FROM dbo.stg_IPRESS;
GO

SELECT TOP (10)
    [Código_Único],
    [Nombre_del_establecimiento],
    [Departamento],
    [Provincia],
    [Distrito],
    [UBIGEO]
FROM dbo.stg_IPRESS;

CREATE TABLE dbo.stg_DAT_CRED
(
    [Anio] NVARCHAR(MAX) NULL,
    [NroMes] NVARCHAR(MAX) NULL,
    [ubigeo] NVARCHAR(MAX) NULL,
    [Departamento] NVARCHAR(MAX) NULL,
    [Provincia] NVARCHAR(MAX) NULL,
    [Distrito] NVARCHAR(MAX) NULL,
    [GrupoEdadCred] NVARCHAR(MAX) NULL,
    [Sexo] NVARCHAR(MAX) NULL,
    [NumControles] NVARCHAR(MAX) NULL,
    [Casos] NVARCHAR(MAX) NULL
);
GO

SELECT
    'IPRESS' AS Dataset,
    COUNT(*) AS TotalRegistros
FROM dbo.stg_IPRESS

UNION ALL

SELECT
    'DAT CRED' AS Dataset,
    COUNT(*) AS TotalRegistros
FROM dbo.stg_DAT_CRED;
GO

-- CONTINUACION

-- Tabla definitiva de establecimientos de salud
-- Recibirá los registros validados desde stg_IPRESS.

IF OBJECT_ID('dbo.IPRESS_Validado', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.IPRESS_Validado
    (
        IdIPRESS INT IDENTITY(1,1) PRIMARY KEY,

        CodigoUnico NVARCHAR(20) NOT NULL,
        NombreEstablecimiento NVARCHAR(500) NOT NULL,

        Institucion NVARCHAR(500) NULL,
        Clasificacion NVARCHAR(MAX) NULL,
        Tipo NVARCHAR(255) NULL,

        Departamento NVARCHAR(100) NOT NULL,
        Provincia NVARCHAR(100) NOT NULL,
        Distrito NVARCHAR(100) NOT NULL,
        UBIGEO NVARCHAR(6) NOT NULL,

        Direccion NVARCHAR(MAX) NULL,

        CodigoDISA NVARCHAR(50) NULL,
        CodigoRed NVARCHAR(50) NULL,
        CodigoMicrorred NVARCHAR(50) NULL,

        DISA NVARCHAR(255) NULL,
        RedSalud NVARCHAR(255) NULL,
        Microrred NVARCHAR(500) NULL,

        CodigoUE NVARCHAR(50) NULL,
        UnidadEjecutora NVARCHAR(500) NULL,

        Categoria NVARCHAR(100) NULL,
        Telefono NVARCHAR(100) NULL,

        Estado NVARCHAR(100) NULL,
        Situacion NVARCHAR(100) NULL,
        Condicion NVARCHAR(100) NULL,

        FechaRegistro DATETIME2 NOT NULL
            DEFAULT SYSDATETIME(),

        CONSTRAINT UQ_IPRESS_CodigoUnico
            UNIQUE (CodigoUnico),

        CONSTRAINT CK_IPRESS_UBIGEO
            CHECK (
                LEN(UBIGEO) = 6
                AND UBIGEO NOT LIKE '%[^0-9]%'
            )
    );
END;
GO
-- COMPROBACION
SELECT
    TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_NAME = 'IPRESS_Validado';


USE BD_DIRESA_LA_LIBERTAD;
GO

-- Tabla definitiva para controles de crecimiento
-- y desarrollo infantil del MINSA.

IF OBJECT_ID('dbo.DAT_CRED_Validado', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DAT_CRED_Validado
    (
        IdCRED INT IDENTITY(1,1) PRIMARY KEY,

        Anio INT NOT NULL,
        NroMes INT NOT NULL,
        UBIGEO NVARCHAR(6) NOT NULL,

        Departamento NVARCHAR(100) NOT NULL,
        Provincia NVARCHAR(100) NOT NULL,
        Distrito NVARCHAR(100) NOT NULL,

        GrupoEdadCred NVARCHAR(100) NOT NULL,
        Sexo NVARCHAR(1) NOT NULL,

        NumControles INT NOT NULL,
        Casos INT NOT NULL,

        FechaRegistro DATETIME2 NOT NULL
            DEFAULT SYSDATETIME(),

        -- Validación del año
        CONSTRAINT CK_CRED_Anio
            CHECK (Anio BETWEEN 2000 AND 2100),

        -- Validación del mes
        CONSTRAINT CK_CRED_Mes
            CHECK (NroMes BETWEEN 1 AND 12),

        -- Validación del código UBIGEO
        CONSTRAINT CK_CRED_UBIGEO
            CHECK (
                LEN(UBIGEO) = 6
                AND UBIGEO NOT LIKE '%[^0-9]%'
            ),

        -- Validación del sexo
        CONSTRAINT CK_CRED_Sexo
            CHECK (Sexo IN ('M', 'F')),

        -- Validación de cantidades
        CONSTRAINT CK_CRED_Controles
            CHECK (NumControles >= 0),

        CONSTRAINT CK_CRED_Casos
            CHECK (Casos >= 0)
    );
END;
GO

-- Verificar que la tabla existe
SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_NAME = 'DAT_CRED_Validado';


-- ==========================================
-- FUNCION: fn_NormalizarUBIGEO
-- OBJETIVO:
-- Normalizar codigos UBIGEO a 6 digitos.
--
-- PARAMETRO:
-- @UBIGEO: codigo original como texto.
--
-- RETORNA:
-- Codigo normalizado o NULL si es invalido.
-- ==========================================

CREATE OR ALTER FUNCTION dbo.fn_NormalizarUBIGEO
(
    @UBIGEO NVARCHAR(MAX)
)
RETURNS NVARCHAR(6)
AS
BEGIN
    DECLARE @Resultado NVARCHAR(6);
    DECLARE @Codigo NVARCHAR(MAX);

    SET @Codigo = LTRIM(RTRIM(@UBIGEO));

    -- Rechazar valores vacios o nulos
    IF @Codigo IS NULL OR @Codigo = ''
        RETURN NULL;

    -- Rechazar caracteres no numericos
    IF @Codigo LIKE '%[^0-9]%'
        RETURN NULL;

    -- Agregar cero a codigos de 5 digitos
    IF LEN(@Codigo) = 5
        SET @Resultado = '0' + @Codigo;

    -- Mantener codigos de 6 digitos
    ELSE IF LEN(@Codigo) = 6
        SET @Resultado = @Codigo;

    -- Rechazar longitudes incorrectas
    ELSE
        RETURN NULL;

    RETURN @Resultado;
END;
GO

--PRUEBA 

USE BD_DIRESA_LA_LIBERTAD;
GO

SELECT
    dbo.fn_NormalizarUBIGEO('20101') AS Prueba1,
    dbo.fn_NormalizarUBIGEO('40108') AS Prueba2,
    dbo.fn_NormalizarUBIGEO('150101') AS Prueba3,
    dbo.fn_NormalizarUBIGEO('ABC123') AS Prueba4,
    dbo.fn_NormalizarUBIGEO('') AS Prueba5;



-- ============================================
-- PROCEDIMIENTO: sp_ValidarCargarIPRESS
-- OBJETIVO: Validar e insertar establecimientos
-- desde stg_IPRESS hacia IPRESS_Validado.
--
-- PARAMETROS: Ninguno.
-- ERRORES: TRY/CATCH y transacciones.
-- ============================================

CREATE OR ALTER PROCEDURE dbo.sp_ValidarCargarIPRESS
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @RegistrosInsertados INT = 0;

    BEGIN TRY

        BEGIN TRANSACTION;

        -- Punto de recuperación
        SAVE TRANSACTION PuntoIPRESS;

        ;WITH DatosValidos AS
        (
            SELECT
                LTRIM(RTRIM([Código_Único]))
                    AS CodigoUnico,

                LTRIM(RTRIM([Nombre_del_establecimiento]))
                    AS NombreEstablecimiento,

                LTRIM(RTRIM([Departamento]))
                    AS Departamento,

                LTRIM(RTRIM([Provincia]))
                    AS Provincia,

                LTRIM(RTRIM([Distrito]))
                    AS Distrito,

                dbo.fn_NormalizarUBIGEO([UBIGEO])
                    AS UBIGEO
            FROM dbo.stg_IPRESS
        ),
        DatosSinDuplicados AS
        (
            SELECT *,
                ROW_NUMBER() OVER
                (
                    PARTITION BY CodigoUnico
                    ORDER BY
                        NombreEstablecimiento,
                        Departamento,
                        Provincia,
                        Distrito,
                        UBIGEO
                ) AS NumeroFila
            FROM DatosValidos
            WHERE
                CodigoUnico IS NOT NULL
                AND CodigoUnico <> ''
                AND LEN(CodigoUnico) <= 20

                AND NombreEstablecimiento IS NOT NULL
                AND NombreEstablecimiento <> ''
                AND LEN(NombreEstablecimiento) <= 500

                AND Departamento IS NOT NULL
                AND Departamento <> ''
                AND LEN(Departamento) <= 100

                AND Provincia IS NOT NULL
                AND Provincia <> ''
                AND LEN(Provincia) <= 100

                AND Distrito IS NOT NULL
                AND Distrito <> ''
                AND LEN(Distrito) <= 100

                AND UBIGEO IS NOT NULL
        )

        INSERT INTO dbo.IPRESS_Validado
        (
            CodigoUnico,
            NombreEstablecimiento,
            Departamento,
            Provincia,
            Distrito,
            UBIGEO
        )
        SELECT
            D.CodigoUnico,
            D.NombreEstablecimiento,
            D.Departamento,
            D.Provincia,
            D.Distrito,
            D.UBIGEO
        FROM DatosSinDuplicados D
        WHERE D.NumeroFila = 1
          AND NOT EXISTS
          (
              SELECT 1
              FROM dbo.IPRESS_Validado V
                   WITH (UPDLOCK, HOLDLOCK)
              WHERE V.CodigoUnico = D.CodigoUnico
          );

        SET @RegistrosInsertados = @@ROWCOUNT;

        COMMIT TRANSACTION;

        SELECT
            'Carga completada correctamente'
                AS Resultado,
            @RegistrosInsertados
                AS RegistrosInsertados;

    END TRY

    BEGIN CATCH

        IF XACT_STATE() = 1
        BEGIN
            ROLLBACK TRANSACTION PuntoIPRESS;
            COMMIT TRANSACTION;
        END
        ELSE IF XACT_STATE() = -1
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        THROW;

    END CATCH
END;
GO
--REGISTROS ACEPTADOS
EXEC dbo.sp_ValidarCargarIPRESS;



-- Cantidad de registros originales y validados
SELECT
    (SELECT COUNT(*)
     FROM dbo.stg_IPRESS) AS RegistrosOriginales,

    (SELECT COUNT(*)
     FROM dbo.IPRESS_Validado) AS RegistrosValidados;
GO

-- Verificar los establecimientos validados
SELECT TOP (10)
    CodigoUnico,
    NombreEstablecimiento,
    Departamento,
    Provincia,
    Distrito,
    UBIGEO
FROM dbo.IPRESS_Validado;



USE BD_DIRESA_LA_LIBERTAD;
GO

-- Identificar posibles problemas en los registros IPRESS

SELECT
    [Código_Único],
    [Nombre_del_establecimiento],
    [Departamento],
    [Provincia],
    [Distrito],
    [UBIGEO],

    CASE
        WHEN [Código_Único] IS NULL
             OR LTRIM(RTRIM([Código_Único])) = ''
            THEN 'Codigo unico vacio'

        WHEN LEN(LTRIM(RTRIM([Código_Único]))) > 20
            THEN 'Codigo unico demasiado largo'

        WHEN [Nombre_del_establecimiento] IS NULL
             OR LTRIM(RTRIM([Nombre_del_establecimiento])) = ''
            THEN 'Nombre vacio'

        WHEN [Departamento] IS NULL
             OR LTRIM(RTRIM([Departamento])) = ''
            THEN 'Departamento vacio'

        WHEN [Provincia] IS NULL
             OR LTRIM(RTRIM([Provincia])) = ''
            THEN 'Provincia vacia'

        WHEN [Distrito] IS NULL
             OR LTRIM(RTRIM([Distrito])) = ''
            THEN 'Distrito vacio'

        WHEN dbo.fn_NormalizarUBIGEO([UBIGEO]) IS NULL
            THEN 'UBIGEO invalido'

        ELSE 'Posible duplicado u otra restriccion'
    END AS MotivoRevision

FROM dbo.stg_IPRESS S

WHERE NOT EXISTS
(
    SELECT 1
    FROM dbo.IPRESS_Validado V
    WHERE V.CodigoUnico =
          LTRIM(RTRIM(S.[Código_Único]))
);


SELECT
    SUM(CantidadRepeticiones - 1)
        AS TotalFilasDuplicadas
FROM
(
    SELECT COUNT(*) AS CantidadRepeticiones
    FROM dbo.stg_IPRESS
    GROUP BY LTRIM(RTRIM([Código_Único]))
    HAVING COUNT(*) > 1
) AS Duplicados;
GO



-- ================================================
-- PROCEDIMIENTO: sp_ValidarCargarDAT_CRED
-- OBJETIVO:
-- Validar y cargar registros de controles CRED.
--
-- PARAMETROS: Ninguno
--
-- VALIDACIONES:
-- Año, mes, UBIGEO, ubicación, sexo,
-- número de control, casos y duplicados.
--
-- CONTROL DE ERRORES:
-- TRY/CATCH, COMMIT, ROLLBACK y SAVEPOINT.
-- ================================================

CREATE OR ALTER PROCEDURE dbo.sp_ValidarCargarDAT_CRED
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Insertados INT = 0;
    DECLARE @Validos INT = 0;
    DECLARE @Duplicados INT = 0;

    -- Evitar conflictos con transacciones externas
    IF @@TRANCOUNT > 0
        THROW 50001,
        'Ejecute el procedimiento sin una transaccion externa.',
        1;

    BEGIN TRY

        -- PASO 1: Convertir los datos originales
        SELECT
            TRY_CONVERT(INT, LTRIM(RTRIM(Anio)))
                AS Anio,

            TRY_CONVERT(INT, LTRIM(RTRIM(NroMes)))
                AS NroMes,

            dbo.fn_NormalizarUBIGEO(ubigeo)
                AS UBIGEO,

            LTRIM(RTRIM(Departamento))
                AS Departamento,

            LTRIM(RTRIM(Provincia))
                AS Provincia,

            LTRIM(RTRIM(Distrito))
                AS Distrito,

            LTRIM(RTRIM(GrupoEdadCred))
                AS GrupoEdadCred,

            UPPER(LTRIM(RTRIM(Sexo)))
                AS Sexo,

            TRY_CONVERT
            (
                INT,
                REPLACE(
                    REPLACE(
                        LTRIM(RTRIM(NumControles)),
                        N'º', N''
                    ),
                    N'°', N''
                )
            ) AS NumControles,

            TRY_CONVERT(INT, LTRIM(RTRIM(Casos)))
                AS Casos

        INTO #DatosConvertidos

        FROM dbo.stg_DAT_CRED;

        -- PASO 2: Filtrar registros validos
        SELECT *
        INTO #DatosValidos
        FROM #DatosConvertidos
        WHERE
            Anio BETWEEN 2000 AND 2100
            AND NroMes BETWEEN 1 AND 12
            AND UBIGEO IS NOT NULL

            AND NULLIF(Departamento, '') IS NOT NULL
            AND LEN(Departamento) <= 100

            AND NULLIF(Provincia, '') IS NOT NULL
            AND LEN(Provincia) <= 100

            AND NULLIF(Distrito, '') IS NOT NULL
            AND LEN(Distrito) <= 100

            AND NULLIF(GrupoEdadCred, '') IS NOT NULL
            AND LEN(GrupoEdadCred) <= 100

            AND Sexo IN ('M', 'F')

            AND NumControles BETWEEN 1 AND 11

            AND Casos >= 0;

        SET @Validos = @@ROWCOUNT;

        -- PASO 3: Identificar claves analiticas repetidas
        -- No se elige arbitrariamente entre valores
        -- potencialmente contradictorios.
        ;WITH Grupos AS
        (
            SELECT
                COUNT(*) AS Cantidad
            FROM #DatosValidos
            GROUP BY
                Anio, NroMes, UBIGEO,
                GrupoEdadCred, Sexo, NumControles
            HAVING COUNT(*) > 1
        )
        SELECT
            @Duplicados = COALESCE(SUM(Cantidad), 0)
        FROM Grupos;

        -- PASO 4: Iniciar transaccion
        BEGIN TRANSACTION;

        SAVE TRANSACTION PuntoDATCRED;

        -- PASO 5: Insertar solo claves no repetidas
        ;WITH DatosUnicos AS
        (
            SELECT
                *,
                COUNT(*) OVER
                (
                    PARTITION BY
                        Anio, NroMes, UBIGEO,
                        GrupoEdadCred, Sexo, NumControles
                ) AS CantidadClave
            FROM #DatosValidos
        )

        INSERT INTO dbo.DAT_CRED_Validado
        (
            Anio,
            NroMes,
            UBIGEO,
            Departamento,
            Provincia,
            Distrito,
            GrupoEdadCred,
            Sexo,
            NumControles,
            Casos
        )
        SELECT
            D.Anio,
            D.NroMes,
            D.UBIGEO,
            D.Departamento,
            D.Provincia,
            D.Distrito,
            D.GrupoEdadCred,
            D.Sexo,
            D.NumControles,
            D.Casos

        FROM DatosUnicos D

        WHERE D.CantidadClave = 1

        AND NOT EXISTS
        (
            SELECT 1
            FROM dbo.DAT_CRED_Validado V
            WHERE V.Anio = D.Anio
              AND V.NroMes = D.NroMes
              AND V.UBIGEO = D.UBIGEO
              AND V.GrupoEdadCred = D.GrupoEdadCred
              AND V.Sexo = D.Sexo
              AND V.NumControles = D.NumControles
        );

        SET @Insertados = @@ROWCOUNT;

        -- PASO 6: Confirmar transaccion
        COMMIT TRANSACTION;

        SELECT
            'Carga DAT CRED completada' AS Resultado,
            @Validos AS RegistrosValidosPorFormato,
            @Duplicados AS FilasConClaveRepetida,
            @Insertados AS RegistrosInsertados;

    END TRY

    BEGIN CATCH

        -- Deshacer la operacion si ocurre un error
        IF @@TRANCOUNT > 0
        BEGIN
            IF XACT_STATE() = 1
                ROLLBACK TRANSACTION PuntoDATCRED;

            ROLLBACK TRANSACTION;
        END;

        -- Devolver el error original
        THROW;

    END CATCH
END;
GO


EXEC dbo.sp_ValidarCargarDAT_CRED;


-- Comprobar los registros de la tabla definitiva
SELECT COUNT(*) AS TotalRegistrosValidados
FROM dbo.DAT_CRED_Validado;
GO

-- Visualizar los primeros 10 registros
SELECT TOP (10)
    Anio,
    NroMes,
    UBIGEO,
    Departamento,
    Provincia,
    Distrito,
    GrupoEdadCred,
    Sexo,
    NumControles,
    Casos
FROM dbo.DAT_CRED_Validado;
GO

-- ============================================
-- TABLA: Log_Auditoria
-- OBJETIVO:
-- Registrar operaciones realizadas sobre
-- las tablas validadas del sistema DIRESA.
-- ============================================

IF OBJECT_ID('dbo.Log_Auditoria', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Log_Auditoria
    (
        IdAuditoria BIGINT IDENTITY(1,1)
            PRIMARY KEY,

        NombreTabla NVARCHAR(100) NOT NULL,

        TipoOperacion NVARCHAR(20) NOT NULL,

        IdRegistro NVARCHAR(100) NULL,

        UsuarioSQL NVARCHAR(128) NOT NULL,

        FechaOperacion DATETIME2 NOT NULL
            DEFAULT SYSDATETIME(),

        Descripcion NVARCHAR(MAX) NULL,

        CONSTRAINT CK_Log_TipoOperacion
            CHECK
            (
                TipoOperacion IN
                (
                    'INSERT',
                    'UPDATE',
                    'DELETE',
                    'RECHAZO'
                )
            )
    );
END;
GO

-- Verificar la tabla
SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_NAME = 'Log_Auditoria';
GO

-- Comprobar registros iniciales
SELECT COUNT(*) AS TotalAuditorias
FROM dbo.Log_Auditoria;

-- ============================================
-- TRIGGER: tr_Auditoria_IPRESS
-- OBJETIVO:
-- Registrar INSERT, UPDATE y DELETE realizados
-- sobre la tabla IPRESS_Validado.
--
-- El trigger admite operaciones de varias filas.
-- ============================================

CREATE OR ALTER TRIGGER dbo.tr_Auditoria_IPRESS
ON dbo.IPRESS_Validado
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Registrar nuevas inserciones
    INSERT INTO dbo.Log_Auditoria
    (
        NombreTabla,
        TipoOperacion,
        IdRegistro,
        UsuarioSQL,
        Descripcion
    )
    SELECT
        'IPRESS_Validado',
        'INSERT',
        CONVERT(NVARCHAR(100), I.IdIPRESS),
        ORIGINAL_LOGIN(),
        'Nuevo establecimiento registrado'
    FROM inserted I
    LEFT JOIN deleted D
        ON I.IdIPRESS = D.IdIPRESS
    WHERE D.IdIPRESS IS NULL;

    -- Registrar modificaciones
    INSERT INTO dbo.Log_Auditoria
    (
        NombreTabla,
        TipoOperacion,
        IdRegistro,
        UsuarioSQL,
        Descripcion
    )
    SELECT
        'IPRESS_Validado',
        'UPDATE',
        CONVERT(NVARCHAR(100), I.IdIPRESS),
        ORIGINAL_LOGIN(),
        'Datos del establecimiento modificados'
    FROM inserted I
    INNER JOIN deleted D
        ON I.IdIPRESS = D.IdIPRESS;

    -- Registrar eliminaciones
    INSERT INTO dbo.Log_Auditoria
    (
        NombreTabla,
        TipoOperacion,
        IdRegistro,
        UsuarioSQL,
        Descripcion
    )
    SELECT
        'IPRESS_Validado',
        'DELETE',
        CONVERT(NVARCHAR(100), D.IdIPRESS),
        ORIGINAL_LOGIN(),
        'Establecimiento eliminado'
    FROM deleted D
    LEFT JOIN inserted I
        ON D.IdIPRESS = I.IdIPRESS
    WHERE I.IdIPRESS IS NULL;
END;
GO

-- Verificar la existencia del trigger
SELECT
    name AS NombreTrigger,
    is_disabled AS EstaDeshabilitado
FROM sys.triggers
WHERE name = 'tr_Auditoria_IPRESS';
GO



-- PRUEBA 1: INSERT
-- Insertar un establecimiento ficticio.

INSERT INTO dbo.IPRESS_Validado
(
    CodigoUnico,
    NombreEstablecimiento,
    Departamento,
    Provincia,
    Distrito,
    UBIGEO
)
VALUES
(
    'TEST_AUD_001',
    'CENTRO DE SALUD PRUEBA DIRESA',
    'LA LIBERTAD',
    'TRUJILLO',
    'TRUJILLO',
    '130101'
);
GO

-- Verificar que se insertó el establecimiento
SELECT
    IdIPRESS,
    CodigoUnico,
    NombreEstablecimiento,
    Departamento,
    Provincia,
    Distrito
FROM dbo.IPRESS_Validado
WHERE CodigoUnico = 'TEST_AUD_001';
GO

SELECT
    IdAuditoria,
    NombreTabla,
    TipoOperacion,
    IdRegistro,
    UsuarioSQL,
    FechaOperacion,
    Descripcion
FROM dbo.Log_Auditoria
WHERE NombreTabla = 'IPRESS_Validado'
ORDER BY IdAuditoria DESC;
GO


USE BD_DIRESA_LA_LIBERTAD;
GO

-- PRUEBA 2: UPDATE
-- Modificar el nombre del establecimiento ficticio.

UPDATE dbo.IPRESS_Validado
SET NombreEstablecimiento =
    'CENTRO DE SALUD PRUEBA MODIFICADO'
WHERE CodigoUnico = 'TEST_AUD_001';
GO

-- Verificar la modificación
SELECT
    IdIPRESS,
    CodigoUnico,
    NombreEstablecimiento
FROM dbo.IPRESS_Validado
WHERE CodigoUnico = 'TEST_AUD_001';
GO

-- Verificar la auditoría
SELECT
    IdAuditoria,
    TipoOperacion,
    IdRegistro,
    UsuarioSQL,
    FechaOperacion,
    Descripcion
FROM dbo.Log_Auditoria
WHERE NombreTabla = 'IPRESS_Validado'
ORDER BY IdAuditoria DESC;
GO

-- PRUEBA 3: DELETE
-- Eliminar únicamente el establecimiento ficticio.

DELETE FROM dbo.IPRESS_Validado
WHERE CodigoUnico = 'TEST_AUD_001';
GO

-- Verificar que el establecimiento fue eliminado
SELECT COUNT(*) AS RegistrosPruebaRestantes
FROM dbo.IPRESS_Validado
WHERE CodigoUnico = 'TEST_AUD_001';
GO

-- Consultar las operaciones registradas
SELECT
    IdAuditoria,
    NombreTabla,
    TipoOperacion,
    IdRegistro,
    UsuarioSQL,
    FechaOperacion,
    Descripcion
FROM dbo.Log_Auditoria
WHERE NombreTabla = 'IPRESS_Validado'
ORDER BY IdAuditoria DESC;
GO



-- ============================================
-- TRIGGER: tr_Integridad_DAT_CRED
-- OBJETIVO:
-- Proteger la integridad de DAT_CRED_Validado.
--
-- CONTROL:
-- Numero de control entre 1 y 11.
-- Claves analiticas sin duplicados.
--
-- EXCEPCIONES:
-- THROW cancela la operacion incorrecta.
-- ============================================

CREATE OR ALTER TRIGGER dbo.tr_Integridad_DAT_CRED
ON dbo.DAT_CRED_Validado
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- VALIDACION 1:
    -- Numero de control entre 1 y 11
    IF EXISTS
    (
        SELECT 1
        FROM inserted
        WHERE NumControles NOT BETWEEN 1 AND 11
    )
    BEGIN
        ROLLBACK TRANSACTION;

        THROW 50002,
            'Integridad: NumControles debe estar entre 1 y 11.',
            1;
    END;

    -- VALIDACION 2:
    -- Evitar claves analiticas repetidas
    IF EXISTS
    (
        SELECT 1
        FROM dbo.DAT_CRED_Validado
        GROUP BY
            Anio,
            NroMes,
            UBIGEO,
            GrupoEdadCred,
            Sexo,
            NumControles
        HAVING COUNT(*) > 1
    )
    BEGIN
        ROLLBACK TRANSACTION;

        THROW 50003,
            'Integridad: existe una clave analitica duplicada.',
            1;
    END;
END;
GO

-- Verificar que el trigger existe y esta habilitado
SELECT
    name AS NombreTrigger,
    is_disabled AS EstaDeshabilitado
FROM sys.triggers
WHERE name = 'tr_Integridad_DAT_CRED';
GO



-- PRUEBA 1: Numero de control invalido.
-- Se espera que el trigger rechace el registro.

BEGIN TRY

    INSERT INTO dbo.DAT_CRED_Validado
    (
        Anio,
        NroMes,
        UBIGEO,
        Departamento,
        Provincia,
        Distrito,
        GrupoEdadCred,
        Sexo,
        NumControles,
        Casos
    )
    VALUES
    (
        2026,
        11,
        '130101',
        'LA LIBERTAD',
        'TRUJILLO',
        'TRUJILLO',
        'PRUEBA',
        'M',
        15,
        10
    );

    PRINT 'Registro insertado.';

END TRY

BEGIN CATCH

    PRINT 'ERROR DETECTADO CORRECTAMENTE:';
    PRINT ERROR_MESSAGE();

END CATCH;
GO

-- Verificar que el registro fue rechazado.
SELECT COUNT(*) AS RegistrosPrueba
FROM dbo.DAT_CRED_Validado
WHERE Anio = 2026
  AND NroMes = 11
  AND GrupoEdadCred = 'PRUEBA';
GO



USE BD_DIRESA_LA_LIBERTAD;
GO

-- PRUEBA 2: Intentar insertar una clave duplicada.
-- Se utiliza una fila existente de DAT_CRED_Validado.

BEGIN TRY

    INSERT INTO dbo.DAT_CRED_Validado
    (
        Anio,
        NroMes,
        UBIGEO,
        Departamento,
        Provincia,
        Distrito,
        GrupoEdadCred,
        Sexo,
        NumControles,
        Casos
    )
    SELECT TOP (1)
        Anio,
        NroMes,
        UBIGEO,
        Departamento,
        Provincia,
        Distrito,
        GrupoEdadCred,
        Sexo,
        NumControles,
        Casos
    FROM dbo.DAT_CRED_Validado
    ORDER BY IdCRED;

    PRINT 'Registro duplicado insertado.';

END TRY

BEGIN CATCH

    PRINT 'ERROR DETECTADO CORRECTAMENTE:';
    PRINT ERROR_MESSAGE();

END CATCH;
GO


USE BD_DIRESA_LA_LIBERTAD;
GO

SELECT COUNT(*) AS TotalRegistrosValidados
FROM dbo.DAT_CRED_Validado;
GO




-- VERIFICACION FINAL DE OBJETOS SQL

SELECT
    'PROCEDIMIENTO' AS TipoObjeto,
    name AS NombreObjeto
FROM sys.procedures
WHERE name IN
(
    'sp_ValidarCargarIPRESS',
    'sp_ValidarCargarDAT_CRED'
)

UNION ALL

SELECT
    'TRIGGER',
    name
FROM sys.triggers
WHERE name IN
(
    'tr_Auditoria_IPRESS',
    'tr_Integridad_DAT_CRED'
)

UNION ALL

SELECT
    'FUNCION',
    name
FROM sys.objects
WHERE name = 'fn_NormalizarUBIGEO'
  AND type IN ('FN', 'IF', 'TF')

ORDER BY TipoObjeto, NombreObjeto;
GO



USE BD_DIRESA_LA_LIBERTAD;
GO

-- Resumen de operaciones auditadas

SELECT
    NombreTabla,
    TipoOperacion,
    COUNT(*) AS CantidadOperaciones
FROM dbo.Log_Auditoria
GROUP BY
    NombreTabla,
    TipoOperacion
ORDER BY
    NombreTabla,
    TipoOperacion;
GO

-- Mostrar los registros de auditoria
SELECT
    IdAuditoria,
    NombreTabla,
    TipoOperacion,
    IdRegistro,
    UsuarioSQL,
    FechaOperacion,
    Descripcion
FROM dbo.Log_Auditoria
ORDER BY IdAuditoria DESC;
GO



USE BD_DIRESA_LA_LIBERTAD;
GO

SELECT
    'IPRESS' AS Dataset,
    (SELECT COUNT(*) FROM dbo.stg_IPRESS)
        AS RegistrosOriginales,
    (SELECT COUNT(*) FROM dbo.IPRESS_Validado)
        AS RegistrosValidados

UNION ALL

SELECT
    'DAT CRED',
    (SELECT COUNT(*) FROM dbo.stg_DAT_CRED),
    (SELECT COUNT(*) FROM dbo.DAT_CRED_Validado);
GO


