# Task #66: đo vấn đề 3 trên dữ liệu ghép 12 chi nhánh. Chuẩn bị theo docs/gd2/d/do-hieu-nang.md, CHƯA chạy 04_optimize_d.sql.
#   powershell -ExecutionPolicy Bypass -File sql/benchmark/d_benchmark.ps1 -Server ".\SQLEXPRESS" -Database FitLife_A59_D_Bench
param([string]$Server = '.\SQLEXPRESS', [Parameter(Mandatory)][string]$Database)
$ErrorActionPreference = 'Stop'
if ($Database -notlike '*_D_Bench*') { throw 'Tên database đo phải chứa _D_Bench' }
$out = Join-Path (Get-Location) 'docs/gd2/d/img'
# Mặc định đăng nhập bằng Windows; SQL Server trong Docker thì đặt biến môi trường SQLCMDUSER, SQLCMDPASSWORD (sqlcmd cũng dùng hai biến này).
$auth = if ($env:SQLCMDPASSWORD) { "User ID=$($env:SQLCMDUSER);Password=$($env:SQLCMDPASSWORD)" } else { 'Integrated Security=True' }
$db = New-Object System.Data.SqlClient.SqlConnection "Data Source=$Server;Initial Catalog=$Database;$auth;Encrypt=False"
$db.Open()
$msg = New-Object Text.StringBuilder
$db.add_InfoMessage({ param($s, $e) [void]$msg.AppendLine($e.Message) })
function Run($sql) {
    $c = $db.CreateCommand(); $c.CommandTimeout = 300; $c.CommandText = $sql; $r = $c.ExecuteReader(); $sets = @()
    do { while ($r.Read()) { $v = New-Object object[] $r.FieldCount; [void]$r.GetValues($v); $sets += ($v -join '|') } } while ($r.NextResult())
    $r.Close(); return , $sets
}
function Median($v) { $s = @($v | Sort-Object); return $s[[int][Math]::Floor(($s.Count - 1) / 2)] }
$rows = @()
# 1 lần làm nóng, 7 lần lấy trung vị (đo ở phía gọi), 1 lần lấy logical reads, 1 lần lấy plan. Trả kết quả để đối chiếu.
function Measure-Case($name, $sql) {
    [void](Run 'SET ARITHABORT ON'); $kq = (Run $sql) -join ';'; $ms = @()
    foreach ($i in 1..7) { $w = [Diagnostics.Stopwatch]::StartNew(); [void](Run $sql); $ms += $w.Elapsed.TotalMilliseconds }
    [void]$msg.Clear(); [void](Run "SET STATISTICS IO, TIME ON; $sql SET STATISTICS IO, TIME OFF;"); $io = $msg.ToString()
    [IO.File]::WriteAllText("$out/$name.txt", $io)
    $reads = 0; foreach ($m in [regex]::Matches($io, '(?<![\w-] )logical reads (\d+)')) { $reads += [int]$m.Groups[1].Value }
    $plan = (Run "SET STATISTICS XML ON; $sql SET STATISTICS XML OFF;") | Where-Object { $_ -like '<ShowPlanXML*' } | Sort-Object Length | Select-Object -Last 1
    [IO.File]::WriteAllText("$out/$name.sqlplan", $plan)
    $script:rows += [pscustomobject]@{ TruongHop = $name; LogicalReads = $reads; ThoiGianMs = [Math]::Round((Median $ms), 2) }
    return $kq
}
function Same($a, $b) { if ($a -ne $b -or !$a) { throw "Kết quả lệch: $a / $b" } }
function Pay($name) {
    $nv = (Run 'SELECT TOP (1) MaNV FROM dbo.NHAN_VIEN WHERE MaCNHienTai = 2 AND ChucVu <> N''PT''')[0]; $ms = @()
    foreach ($i in 1..200) {
        $w = [Diagnostics.Stopwatch]::StartNew()
        [void](Run "SET NOCOUNT ON; DECLARE @m UNIQUEIDENTIFIER = NEWID(); EXEC dbo.d_ThanhToan @m, $nv, $(60000 + $i), 0, N'Thẻ', N'[{""MaHM"":1,""SoLuong"":1,""DonGia"":600000}]'")
        $ms += $w.Elapsed.TotalMilliseconds
    }
    $script:rows += [pscustomobject]@{ TruongHop = $name; LogicalReads = $null; ThoiGianMs = [Math]::Round((Median $ms), 2) }
}
# Tháng trước, chi nhánh 1.
$t = (Run "SELECT CONVERT(CHAR(8), DATEADD(MONTH, -1, DATETRUNC(MONTH, DATEADD(HOUR, 7, SYSUTCDATETIME()))), 112), CONVERT(CHAR(8), DATETRUNC(MONTH, DATEADD(HOUR, 7, SYSUTCDATETIME())), 112), CONVERT(CHAR(8), DATEADD(DAY, -45, DATEADD(HOUR, 7, SYSUTCDATETIME())), 112)")[0].Split('|')
$goc = "SELECT SUM(TongTien) FROM dbo.HOA_DON WHERE MaCN = 1 AND NgayLap >= '$($t[0])' AND NgayLap < '$($t[1])' OPTION (EXPAND VIEWS);"
Pay 'D1-1-truoc-toi-uu'
$a = Measure-Case 'D2-1-bang-goc' $goc
$file = [IO.File]::ReadAllText((Join-Path (Get-Location) 'sql/04_optimize_d.sql'))
$ix = [regex]::Match($file, 'CREATE INDEX IX_D_ChiNhanh[^;]+;').Value; if (!$ix) { throw 'Không tìm thấy IX_D_ChiNhanh' }
$lo = [regex]::Split($file.Replace($ix, ''), '(?m)^GO\s*$') | Where-Object { $_.Trim() }
[void](Run $lo[0]); [void](Run $lo[1])
Same $a (Measure-Case 'D2-2-phan-vung' $goc)
[void](Run $ix)
Same $a (Measure-Case 'D2-3-index' $goc)
[void](Run $lo[2]); [void](Run $lo[3])
Same $a (Measure-Case 'D2-4-bang-tong-hop' "SELECT SUM(ThucThu) FROM dbo.d_TheoNgay WITH (NOEXPAND) WHERE MaCN = 1 AND Ngay >= '$($t[0])' AND Ngay < '$($t[1])';")
[void](Measure-Case 'D2-hang-muc-6-thang' "EXEC dbo.d_DoanhThu '$(([datetime]::ParseExact($t[1],'yyyyMMdd',$null)).AddMonths(-6).ToString('yyyyMMdd'))', '$($t[1])', NULL, N'Gym';")
Pay 'D1-2-sau-toi-uu'
# Lấp đầy của một ngày cách đây 45 ngày, chi nhánh 1.
$cu = @"
WITH Moc AS (SELECT MaCN, SucChua, DATEADD(HOUR, value, CONVERT(DATETIME2, '$($t[2])')) T FROM dbo.CHI_NHANH CROSS JOIN GENERATE_SERIES(0, 23) WHERE MaCN = 1)
SELECT m.MaCN, DATEPART(HOUR, T) Gio, COUNT(c.MaCN) SoNguoi, m.SucChua, CAST(100.0 * COUNT_BIG(c.MaCN) / m.SucChua AS DECIMAL(15, 2)) TyLe
FROM Moc m LEFT JOIN dbo.CHECK_IN c ON c.MaCN = m.MaCN AND c.ThoiGianVao <= T AND (c.ThoiGianRa IS NULL OR c.ThoiGianRa > T)
GROUP BY m.MaCN, m.SucChua, T ORDER BY m.MaCN, T OPTION (RECOMPILE);
"@
# Ứng viên: job cuối ngày đóng mọi phiên (quyết định 22) nên không phiên nào dài quá 1 ngày, chỉ cần đọc từ hôm trước.
$ld = $cu.Replace('c.ThoiGianVao <= T', 'c.ThoiGianVao <= T AND c.ThoiGianVao > DATEADD(DAY, -1, T)')
$b = Measure-Case 'D3-1-khong-index' $cu
[void](Run 'CREATE INDEX IX_Thu_Ra ON dbo.CHECK_IN (MaCN, ThoiGianRa) INCLUDE (ThoiGianVao)')
Same $b (Measure-Case 'D3-2-index-theo-gio-ra' $cu)
[void](Run 'DROP INDEX IX_Thu_Ra ON dbo.CHECK_IN; CREATE INDEX IX_Thu_Vao ON dbo.CHECK_IN (MaCN, ThoiGianVao) INCLUDE (ThoiGianRa)')
Same $b (Measure-Case 'D3-3-index-theo-gio-vao' $ld)
$lech = (Run "SELECT COUNT(*) FROM (SELECT MaCN, CONVERT(DATE, NgayLap) d, SUM(TongTien) t FROM dbo.HOA_DON GROUP BY MaCN, CONVERT(DATE, NgayLap)) h FULL JOIN dbo.d_TheoNgay v WITH (NOEXPAND) ON v.MaCN = h.MaCN AND v.Ngay = h.d WHERE ISNULL(v.ThucThu, -1) <> ISNULL(h.t, -1)")[0]
$ver = (Run "SELECT CONCAT(CONVERT(VARCHAR(50), SERVERPROPERTY('ProductVersion')), ' ', CONVERT(VARCHAR(80), SERVERPROPERTY('Edition')))")[0]
$db.Close()
$txt = "$(Get-Date -Format 'yyyy-MM-dd HH:mm') | SQL Server $ver`r`n" + ($rows | Format-Table -AutoSize | Out-String -Width 200) + "Ngày/chi nhánh lệch giữa bảng tổng hợp và HOA_DON: $lech`r`n"
[IO.File]::WriteAllText("$out/ket-qua.txt", $txt, (New-Object Text.UTF8Encoding $false)); Write-Host $txt
if ($lech -ne '0') { throw 'Bảng tổng hợp lệch' }
