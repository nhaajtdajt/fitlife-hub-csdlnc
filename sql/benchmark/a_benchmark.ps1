# Task #63: đo module A trên dữ liệu ghép thật (LICH_HEN_PT của module C), database dựng bằng sql/setup_demo.sql.
# Script tạm bỏ IX_A_LSCT_BaoPhu để đo trường hợp không có, rồi tạo lại; không đổi dữ liệu nghiệp vụ.
#   powershell -ExecutionPolicy Bypass -File sql/benchmark/a_benchmark.ps1 -Server ".\SQLEXPRESS" -Database FitLife_Demo
param([string]$Server = '.\SQLEXPRESS', [string]$Database = 'FitLife_Demo')
$ErrorActionPreference = 'Stop'
if ($Database -notlike 'FitLife_Demo*') { throw 'Chạy trên database dựng bằng sql/setup_demo.sql' }
$out = Join-Path (Get-Location) 'docs/gd2/a/img'
# Mặc định đăng nhập bằng Windows; SQL Server trong Docker thì đặt biến môi trường SQLCMDUSER, SQLCMDPASSWORD (sqlcmd cũng dùng hai biến này).
$auth = if ($env:SQLCMDPASSWORD) { "User ID=$($env:SQLCMDUSER);Password=$($env:SQLCMDPASSWORD)" } else { 'Integrated Security=True' }
$db = New-Object System.Data.SqlClient.SqlConnection "Data Source=$Server;Initial Catalog=$Database;$auth;Encrypt=False"
$db.Open()
$msg = New-Object Text.StringBuilder
$db.add_InfoMessage({ param($s, $e) [void]$msg.AppendLine($e.Message) })
function Run($sql) {
    $c = $db.CreateCommand(); $c.CommandTimeout = 300; $c.CommandText = $sql; $r = $c.ExecuteReader(); $sets = New-Object Collections.Generic.List[string]; $v = $null
    do { while ($r.Read()) { if ($sets.Count -eq 0 -or $v.Length -ne $r.FieldCount) { $v = New-Object object[] $r.FieldCount }; [void]$r.GetValues($v); $sets.Add([string]::Join('|', $v)) } } while ($r.NextResult())
    $r.Close(); return , $sets.ToArray()
}
function Doc($sql) { $c = $db.CreateCommand(); $c.CommandTimeout = 300; $c.CommandText = $sql; $r = $c.ExecuteReader(); do { while ($r.Read()) { } } while ($r.NextResult()); $r.Close() }
function Median($v) { $s = @($v | Sort-Object); return $s[[int][Math]::Floor(($s.Count - 1) / 2)] }
$rows = @()
# 1 lần làm nóng, 7 lần lấy trung vị (đo ở phía gọi), 1 lần lấy logical reads, 1 lần lấy plan. Trả kết quả để đối chiếu.
function Measure-Case($name, $sql) {
    [void](Run 'SET ARITHABORT ON'); $kq = (Run $sql) -join ';'; $ms = @()
    foreach ($i in 1..7) { $w = [Diagnostics.Stopwatch]::StartNew(); Doc $sql; $ms += $w.Elapsed.TotalMilliseconds }
    [void]$msg.Clear(); Doc "SET STATISTICS IO, TIME ON; $sql SET STATISTICS IO, TIME OFF;"; $io = $msg.ToString()
    [IO.File]::WriteAllText("$out/$name.txt", $io)
    $reads = 0; foreach ($m in [regex]::Matches($io, '(?<![\w-] )logical reads (\d+)')) { $reads += [int]$m.Groups[1].Value }
    $plan = (Run "SET STATISTICS XML ON; $sql SET STATISTICS XML OFF;") | Where-Object { $_ -like '<ShowPlanXML*' } | Sort-Object Length | Select-Object -Last 1
    [IO.File]::WriteAllText("$out/$name.sqlplan", $plan)
    $script:rows += [pscustomobject]@{ TruongHop = $name; LogicalReads = $reads; ThoiGianMs = [Math]::Round((Median $ms), 2) }
    return $kq
}
function Same($a, $b) { if ($a -ne $b -or !$a) { throw "Kết quả lệch: $a / $b" } }
$t = (Run "SELECT YEAR(d), MONTH(d) FROM (SELECT DATEADD(MONTH, -1, DATEADD(HOUR, 7, SYSUTCDATETIME())) AS d) AS x")[0].Split('|')
$pt = (Run "SELECT TOP (1) l.MaNV FROM dbo.LICH_HEN_PT AS l WHERE YEAR(l.NgayTap) = $($t[0]) AND MONTH(l.NgayTap) = $($t[1]) AND l.TrangThai = 2 GROUP BY l.MaNV HAVING COUNT(DISTINCT l.MaCN) = 2 ORDER BY l.MaNV")[0]
$ngay = "DATEFROMPARTS($($t[0]), $($t[1]), 10)"
$bu = (Run "SELECT YEAR(d), MONTH(d) FROM (SELECT TOP (1) NgayTap AS d FROM dbo.LICH_HEN_PT WHERE TrangThai = 2 GROUP BY YEAR(NgayTap), MONTH(NgayTap), NgayTap ORDER BY NgayTap DESC) AS x")[0].Split('|')
Write-Host "PT đo: $pt, tháng có điều chuyển: $($t[1])/$($t[0]), tháng nhiều lịch: $($bu[1])/$($bu[0])"
$ix = 'IX_Thu_LSCT'; [void](Run "DROP INDEX IF EXISTS $ix ON dbo.LICH_SU_CONG_TAC; DROP INDEX IF EXISTS IX_A_LSCT_BaoPhu ON dbo.LICH_SU_CONG_TAC")
$tra = "SELECT MaCN FROM dbo.LICH_SU_CONG_TAC {0} WHERE MaNV = $pt AND NgayBatDau <= $ngay AND (NgayKetThuc IS NULL OR NgayKetThuc >= $ngay);"
# Bỏ thời điểm báo cáo khi đối chiếu vì nó đổi theo lúc chạy.
function KhopBaoCao($a, $b) { Same ($a -replace '^[^|]*\|', '') ($b -replace '^[^|]*\|', '') }
$k = Measure-Case 'A1-tra-1-quet-bang' ($tra -f 'WITH (INDEX(1))')
Same $k (Measure-Case 'A1-tra-2-unique-MaNV-NgayBatDau' ($tra -f ''))
$motPT = "EXEC dbo.a_TinhHoaHong $($t[0]), $($t[1]), $pt;"; $tatCa = "EXEC dbo.a_TinhHoaHong $($bu[0]), $($bu[1]);"
$h1 = Measure-Case 'A1-hoahong-motPT-1' $motPT
$h2 = Measure-Case 'A1-hoahong-toanbo-1' $tatCa
[void](Run "CREATE INDEX $ix ON dbo.LICH_SU_CONG_TAC (MaNV, NgayBatDau) INCLUDE (MaCN, NgayKetThuc)")
Same $k (Measure-Case 'A1-tra-3-index-bao-phu' ($tra -f ''))
KhopBaoCao $h1 (Measure-Case 'A1-hoahong-motPT-2-index-bao-phu' $motPT)
KhopBaoCao $h2 (Measure-Case 'A1-hoahong-toanbo-2-index-bao-phu' $tatCa)
[void](Run "DROP INDEX $ix ON dbo.LICH_SU_CONG_TAC; CREATE INDEX IX_A_LSCT_BaoPhu ON dbo.LICH_SU_CONG_TAC (MaNV, NgayBatDau) INCLUDE (MaCN, NgayKetThuc)")
$ds = 'SELECT MaNV, HoTen, SDT, ChucVu FROM dbo.NHAN_VIEN {0} WHERE MaCNHienTai = 1 ORDER BY MaNV;'
$d = Measure-Case 'A3-danhsach-1-quet-bang' ($ds -f 'WITH (INDEX(1))')
Same $d (Measure-Case 'A3-danhsach-2-co-index' ($ds -f ''))
$sai = Run "EXEC dbo.x_HoaHongSai $($t[0]), $($t[1])"
$ver = (Run "SELECT CONCAT(CONVERT(VARCHAR(50), SERVERPROPERTY('ProductVersion')), ' ', CONVERT(VARCHAR(80), SERVERPROPERTY('Edition')), ', lịch PT: ', (SELECT COUNT(*) FROM dbo.LICH_HEN_PT), ', giai đoạn công tác: ', (SELECT COUNT(*) FROM dbo.LICH_SU_CONG_TAC))")[0]
$db.Close()
$txt = "$(Get-Date -Format 'yyyy-MM-dd HH:mm') | SQL Server $ver`r`nPT $pt, tháng $($t[1])/$($t[0]); toàn bộ: tháng $($bu[1])/$($bu[0])`r`n" + ($rows | Format-Table -AutoSize | Out-String -Width 200) +
    "Tính theo chi nhánh hiện tại (sai) so với tại ngày dạy (đúng), tháng $($t[1])/$($t[0]):`r`nSoBuoi|BuoiSaiChiNhanh|PTBiAnhHuong|TienDung|TienSai`r`n$($sai[0])`r`n"
[IO.File]::WriteAllText("$out/ket-qua.txt", $txt, (New-Object Text.UTF8Encoding $false)); Write-Host $txt
