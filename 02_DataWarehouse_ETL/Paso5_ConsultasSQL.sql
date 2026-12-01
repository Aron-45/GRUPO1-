USE DW_DIRESA_LA_LIBERTAD;
GO
-- Casos nacionales por departamento
SELECT u.Departamento,SUM(f.Casos) AS TotalCasos
FROM dbo.Fact_CRED f JOIN dbo.Dim_Ubicacion u ON f.UbicacionKey=u.UbicacionKey
GROUP BY u.Departamento ORDER BY TotalCasos DESC;
-- Casos mensuales La Libertad (año 2017, según fuente)
SELECT t.Anio,t.NroMes,t.NombreMes,SUM(f.Casos) AS TotalCasos
FROM dbo.Fact_CRED f
JOIN dbo.Dim_Tiempo t ON t.TiempoKey=f.TiempoKey
JOIN dbo.Dim_Ubicacion u ON u.UbicacionKey=f.UbicacionKey
WHERE u.Departamento=N'LA LIBERTAD'
GROUP BY t.Anio,t.NroMes,t.NombreMes ORDER BY t.Anio,t.NroMes;
-- Edad y sexo La Libertad
SELECT e.GrupoEdadCred,s.Sexo,SUM(f.Casos) AS TotalCasos
FROM dbo.Fact_CRED f
JOIN dbo.Dim_Edad e ON e.EdadKey=f.EdadKey
JOIN dbo.Dim_Sexo s ON s.SexoKey=f.SexoKey
JOIN dbo.Dim_Ubicacion u ON u.UbicacionKey=f.UbicacionKey
WHERE u.Departamento=N'LA LIBERTAD'
GROUP BY e.GrupoEdadCred,s.Sexo ORDER BY e.GrupoEdadCred,s.Sexo;
-- Conciliación
SELECT (SELECT COUNT(*) FROM dbo.Fact_CRED) AS Hechos,
 (SELECT SUM(Casos) FROM dbo.ETL_CRED_Stage) AS CasosStaging,
 (SELECT SUM(Casos) FROM dbo.Fact_CRED) AS CasosDW;
SELECT TOP(10) * FROM dbo.Log_ETL ORDER BY IdLog DESC;
GO
