$ErrorActionPreference='Stop'
$folder=Join-Path (Get-Location) 'docs/gd2/d/img'
[IO.Directory]::CreateDirectory($folder) | Out-Null
$db=New-Object System.Data.SqlClient.SqlConnection 'Server=localhost;Initial Catalog=FitLife_D_Kiet_Demo;Integrated Security=SSPI;TrustServerCertificate=True'
$db.Open()
$log=New-Object Text.StringBuilder
$db.add_InfoMessage({param($sender,$eventArgs) [void]$log.AppendLine($eventArgs.Message)})
function Measure-Report($name,$query) {
    $cmd=$db.CreateCommand()
    $cmd.CommandTimeout=120
    $cmd.CommandText="SET ARITHABORT ON
    SET STATISTICS IO,TIME,XML ON;
    $query
    SET STATISTICS IO,TIME,XML OFF"
    [void]$log.Clear()
    $reader=$cmd.ExecuteReader()
    $rows=@()
    do {
        while ($reader.Read()) {
            if ($reader.GetName(0) -like '*Showplan*') {
                [IO.File]::WriteAllText("$folder/$name.sqlplan",$reader.GetString(0))
            } else {
                $values=New-Object object[] $reader.FieldCount
                [void]$reader.GetValues($values)
                $rows+=$values -join ','
            }
        }
    } while ($reader.NextResult())
    $reader.Close()
    [IO.File]::WriteAllText("$folder/$name.txt",($rows -join "`n")+"`n"+$log.ToString())
    Write-Host $name $rows.Count $rows[0]
    return $rows
}
$raw="SELECT SUM(TongTien) FROM dbo.HOA_DON WHERE MaCN=1 AND NgayLap>='20251001' AND NgayLap<'20251101' OPTION(EXPAND VIEWS);"
$hour="WITH Moc AS (SELECT DATEADD(hour,value,CAST('20251001' AS datetime2)) T FROM GENERATE_SERIES(0,23))
SELECT T,COUNT(c.MaCN) FROM Moc LEFT JOIN dbo.CHECK_IN c ON c.MaCN=1 AND c.ThoiGianVao<=T
AND (c.ThoiGianRa>T OR c.ThoiGianRa IS NULL) GROUP BY T ORDER BY T;"
try {
    $check=$db.CreateCommand()
    $check.CommandText="SELECT OBJECT_ID('dbo.d_TheoNgay')"
    if ($check.ExecuteScalar() -isnot [DBNull]) { throw 'Use a fresh benchmark database' }
    $sales=Measure-Report 'D2-base' $raw
    $hours=Measure-Report 'D3-base' $hour
    sqlcmd -S localhost -E -C -b -f 65001 -d FitLife_D_Kiet_Demo -i sql/04_optimize_d.sql
    if ($LASTEXITCODE) { throw 'DDL failed' }
    # Index on C fixture only
    $check.CommandText='CREATE INDEX IX_C_Demo ON dbo.CHECK_IN(MaCN,ThoiGianRa) INCLUDE(ThoiGianVao)'
    [void]$check.ExecuteNonQuery()
    $indexed=Measure-Report 'D2-index' $raw
    $view=Measure-Report 'D2-view' "SELECT SUM(ThucThu) FROM dbo.d_TheoNgay WITH(NOEXPAND) WHERE MaCN=1 AND Ngay>='20251001' AND Ngay<'20251101';"
    $after=Measure-Report 'D3-index' $hour
    if ($sales -ne $view -or $sales -ne $indexed -or (Compare-Object $hours $after)) { throw 'Result mismatch' }
} finally { $db.Close() }
