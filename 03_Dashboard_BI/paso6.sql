USE DW_DIRESA_LA_LIBERTAD;
GO

-- 1. Roll-up: Departamento > Provincia > Distrito
SELECT u.Departamento, u.Provincia, u.Distrito, SUM(f.Casos) AS TotalCasos
FROM dbo.Fact_CRED f
JOIN dbo.Dim_Ubicacion u ON f.UbicacionKey = u.UbicacionKey
WHERE u.Departamento = N'LA LIBERTAD'
GROUP BY ROLLUP (u.Departamento, u.Provincia, u.Distrito)
ORDER BY u.Provincia, u.Distrito;

-- 2. Drill-down: Provincia > Distrito (Trujillo)
SELECT u.Provincia, u.Distrito, SUM(f.Casos) AS TotalCasos
FROM dbo.Fact_CRED f
JOIN dbo.Dim_Ubicacion u ON f.UbicacionKey = u.UbicacionKey
WHERE u.Departamento = N'LA LIBERTAD' AND u.Provincia = N'TRUJILLO'
GROUP BY u.Provincia, u.Distrito
ORDER BY TotalCasos DESC;

-- 3. Slice: Mes fijo = Agosto
SELECT u.Provincia, SUM(f.Casos) AS TotalCasos
FROM dbo.Fact_CRED f
JOIN dbo.Dim_Ubicacion u ON f.UbicacionKey = u.UbicacionKey
JOIN dbo.Dim_Tiempo t ON f.TiempoKey = t.TiempoKey
WHERE u.Departamento = N'LA LIBERTAD' AND t.Anio = 2017 AND t.NroMes = 8
GROUP BY u.Provincia
ORDER BY TotalCasos DESC;

-- 4. Dice: Meses 1 y 8, Sexo = F
SELECT t.NombreMes, s.Sexo, e.GrupoEdadCred, SUM(f.Casos) AS TotalCasos
FROM dbo.Fact_CRED f
JOIN dbo.Dim_Ubicacion u ON f.UbicacionKey = u.UbicacionKey
JOIN dbo.Dim_Tiempo t ON f.TiempoKey = t.TiempoKey
JOIN dbo.Dim_Sexo s ON f.SexoKey = s.SexoKey
JOIN dbo.Dim_Edad e ON f.EdadKey = e.EdadKey
WHERE u.Departamento = N'LA LIBERTAD' AND t.NroMes IN (1, 8) AND s.Sexo = N'F'
GROUP BY t.NombreMes, s.Sexo, e.GrupoEdadCred
ORDER BY t.NombreMes, e.GrupoEdadCred;
GO