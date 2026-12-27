# Task #64: đo các giải pháp của module B. Chỉ chạy trên database đo riêng: script tạo/xóa chỉ mục thử và lập hóa đơn thử.
# Chuẩn bị theo docs/gd2/b/do-hieu-nang.md, rồi chạy từ thư mục gốc:
#   powershell -ExecutionPolicy Bypass -File sql/benchmark/b_benchmark.ps1 -Server ".\SQLEXPRESS" -Database FitLife_A59_B_Bench
param([string]$Server = '.\SQLEXPRESS', [Parameter(Mandatory)][string]$Database, [int]$Payments = 200, [int]$Workers = 8)
$ErrorActionPreference = 'Stop'
if ($Database -notlike '*_B_Bench*') { throw 'Tên database đo phải chứa _B_Bench' }
$out = Join-Path (Get-Location) 'docs/gd2/b/img'
# Mặc định đăng nhập bằng Windows; SQL Server trong Docker thì đặt biến môi trường SQLCMDUSER, SQLCMDPASSWORD (sqlcmd cũng dùng hai biến này).
$auth = if ($env:SQLCMDPASSWORD) { "User ID=$($env:SQLCMDUSER);Password=$($env:SQLCMDPASSWORD)" } else { 'Integrated Security=True' }
$cs = "Data Source=$Server;Initial Catalog=$Database;$auth;Encrypt=False;Max Pool Size=50"
$db = New-Object System.Data.SqlClient.SqlConnection $cs
$db.Open()
$msg = New-Object Text.StringBuilder
$db.add_InfoMessage({ param($s, $e) [void]$msg.AppendLine($e.Message) })
function Run($sql) {
    $c = $db.CreateCommand(); $c.CommandTimeout = 300; $c.CommandText = $sql
    $r = $c.ExecuteReader(); $sets = @()
    do { while ($r.Read()) { $sets += [string]$r.GetValue(0) } } while ($r.NextResult())
    $r.Close(); return , $sets
}
function Median($v) { $s = @($v | Sort-Object); return $s[[int][Math]::Floor(($s.Count - 1) / 2)] }
$rows = @()
# Chạy 1 lần làm nóng cache, 11 lần lấy trung vị thời gian (đo ở phía gọi, gồm cả đường truyền và đọc kết quả), 1 lần lấy logical reads, 1 lần lấy plan.
function Measure-Case($name, $sql) {
    [void](Run "SET ARITHABORT ON; $sql")
    $ms = @()
    foreach ($i in 1..11) {
        $w = [Diagnostics.Stopwatch]::StartNew(); [void](Run $sql); $ms += $w.Elapsed.TotalMilliseconds
    }
    [void]$msg.Clear(); [void](Run "SET STATISTICS IO, TIME ON; $sql SET STATISTICS IO, TIME OFF;")
    $io = $msg.ToString(); [IO.File]::WriteAllText("$out/$name.txt", $io)
    $reads = 0; foreach ($m in [regex]::Matches($io, '(?<![\w-] )logical reads (\d+)')) { $reads += [int]$m.Groups[1].Value }
    $plan = (Run "SET STATISTICS XML ON; $sql SET STATISTICS XML OFF;") | Where-Object { $_ -like '<ShowPlanXML*' }
    # Lấy plan của câu lệnh đắt nhất trong lô.
    $big = $plan | Sort-Object { [double](([regex]::Match($_, 'StatementSubTreeCost="([^"]+)"').Groups[1].Value) -replace '^$', '0') } | Select-Object -Last 1
    [IO.File]::WriteAllText("$out/$name.sqlplan", $big)
    $script:rows += [pscustomobject]@{ TruongHop = $name; LogicalReads = $reads; ThoiGianMs = [Math]::Round((Median $ms), 2) }
    Write-Host ('{0,-34} reads={1,7} ms={2,9:N2}' -f $name, $reads, (Median $ms))
}
$hv = (Run "SELECT TOP (1) MaHV FROM dbo.HOA_DON WHERE MaHV > 60000 GROUP BY MaHV HAVING COUNT(*) = 10 ORDER BY MaHV")[0]
$sdt = (Run "SELECT SDT FROM dbo.HOI_VIEN WHERE MaHV = $hv")[0]
$nam = "NgayLap >= DATEFROMPARTS(YEAR(DATEADD(HOUR, 7, SYSUTCDATETIME())), 1, 1) AND NgayLap < DATEFROMPARTS(YEAR(DATEADD(HOUR, 7, SYSUTCDATETIME())) + 1, 1, 1)"
Write-Host "Hội viên đo: $hv"
[void](Run "DROP INDEX IF EXISTS IX_Thu_HoaDon ON dbo.HOA_DON; DROP INDEX IF EXISTS IX_Thu_Hang ON dbo.HOI_VIEN; DROP INDEX IF EXISTS IX_B_GOI_HOI_VIEN_HoiVien ON dbo.GOI_HOI_VIEN;
    UPDATE STATISTICS dbo.HOA_DON WITH FULLSCAN; UPDATE STATISTICS dbo.HOI_VIEN WITH FULLSCAN; UPDATE STATISTICS dbo.GOI_HOI_VIEN WITH FULLSCAN;")

$hang = "Hang = CASE WHEN {0} >= 50000000 THEN 'Platinum' WHEN {0} >= 20000000 THEN 'Gold' ELSE 'Silver' END"
$congLai = "BEGIN TRAN; UPDATE v SET TongChiTieu = t.Tong, $($hang -f 't.Tong') FROM dbo.HOI_VIEN v
    CROSS JOIN (SELECT ISNULL(SUM(TongTien), 0) AS Tong FROM dbo.HOA_DON WHERE MaHV = $hv AND $nam) t WHERE v.MaHV = $hv; ROLLBACK;"
$congDon = "BEGIN TRAN; UPDATE dbo.HOI_VIEN SET TongChiTieu = TongChiTieu + 600000, DiemTichLuy = DiemTichLuy + 6, $($hang -f 'TongChiTieu + 600000') WHERE MaHV = $hv; ROLLBACK;"
$lichSu = "EXEC dbo.b_LichSuDiem $hv;"
$goi = "EXEC dbo.b_TraCuuHoiVien @SDT = '$sdt';"
$dem = 'EXEC dbo.b_ThongKeHang;'
$ix = 'CREATE INDEX IX_Thu_HoaDon ON dbo.HOA_DON (MaHV, NgayLap) INCLUDE (TongTien)'

Measure-Case 'B1-1-cong-lai' $congLai
Measure-Case 'B1-lichsu-1-khong-index' $lichSu
[void](Run $ix)
Measure-Case 'B1-2-cong-lai-co-index' $congLai
Measure-Case 'B1-lichsu-2-co-index' $lichSu
[void](Run 'DROP INDEX IX_Thu_HoaDon ON dbo.HOA_DON')
Measure-Case 'B1-3-cong-don' $congDon

Measure-Case 'B2-1-khong-index' $goi
Measure-Case 'B2-saphethan-1-khong-index' 'EXEC dbo.b_SapHetHan 1;'
[void](Run 'CREATE INDEX IX_B_GOI_HOI_VIEN_HoiVien ON dbo.GOI_HOI_VIEN (MaHV, NgayHetHan)')
Measure-Case 'B2-2-index-chi-co-khoa' $goi
[void](Run 'CREATE INDEX IX_B_GOI_HOI_VIEN_HoiVien ON dbo.GOI_HOI_VIEN (MaHV, NgayHetHan) INCLUDE (MaHM, NgayKichHoat, SoBuoiConLai) WITH (DROP_EXISTING = ON)')
Measure-Case 'B2-3-index-bao-phu' $goi
Measure-Case 'B2-saphethan-2-co-index' 'EXEC dbo.b_SapHetHan 1;'
Measure-Case 'B2-sdt-1-tham-so-nvarchar' "EXEC sys.sp_executesql N'SELECT MaHV FROM dbo.HOI_VIEN WHERE SDT = @p', N'@p NVARCHAR(10)', N'$sdt';"
Measure-Case 'B2-sdt-2-tham-so-varchar' "EXEC sys.sp_executesql N'SELECT MaHV FROM dbo.HOI_VIEN WHERE SDT = @p', N'@p VARCHAR(10)', '$sdt';"

Measure-Case 'B3-1-tinh-tu-hoa-don' "SELECT Hang, COUNT(*) FROM (SELECT CASE WHEN ISNULL(h.t, 0) >= 50000000 THEN 'Platinum' WHEN ISNULL(h.t, 0) >= 20000000 THEN 'Gold' ELSE 'Silver' END AS Hang
    FROM dbo.HOI_VIEN v LEFT JOIN (SELECT MaHV, SUM(TongTien) t FROM dbo.HOA_DON WHERE $nam GROUP BY MaHV) h ON h.MaHV = v.MaHV) x GROUP BY Hang;"
Measure-Case 'B3-2-dem-cot-hang' $dem
[void](Run 'CREATE INDEX IX_Thu_Hang ON dbo.HOI_VIEN (Hang)')
Measure-Case 'B3-3-dem-co-index-hang' $dem
[void](Run 'DROP INDEX IX_Thu_Hang ON dbo.HOI_VIEN')

# Thanh toán trọn vẹn qua d_ThanhToan của D, thay phần cộng dồn bằng cộng lại hóa đơn để so sánh.
$file = [IO.File]::ReadAllText((Join-Path (Get-Location) 'sql/02_procs_b.sql'))
$moi = [regex]::Match($file, '(?s)CREATE OR ALTER PROCEDURE dbo\.sp_CapNhatDiemHang.*?\r?\nGO').Value -replace '\r?\nGO$', ''
$cu = [regex]::Replace($moi, 'SET @CongNam = IIF[^;]+;', "SET @CongNam = (SELECT ISNULL(SUM(TongTien), 0) FROM dbo.HOA_DON WHERE MaHV = @MaHV AND $nam)
        - (SELECT TongChiTieu FROM dbo.HOI_VIEN WHERE MaHV = @MaHV);")
if ($moi -eq $cu -or !$moi) { throw 'Không tạo được phiên bản cộng lại' }
$nv = (Run 'SELECT TOP (1) MaNV FROM dbo.NHAN_VIEN WHERE MaCNHienTai = 1 AND ChucVu <> N''PT''')[0]
$worker = {
    param($cs, $n, $seed, $nv)
    $c = New-Object System.Data.SqlClient.SqlConnection $cs; $c.Open()
    $rnd = New-Object Random $seed; $t = @(); $loi = @()
    foreach ($i in 1..$n) {
        $k = $c.CreateCommand(); $k.CommandTimeout = 120
        $k.CommandText = 'EXEC dbo.d_ThanhToan @m, @nv, @hv, 0, N''Thẻ'', N''[{"MaHM":1,"SoLuong":1,"DonGia":600000}]'''
        [void]$k.Parameters.AddWithValue('@m', [guid]::NewGuid()); [void]$k.Parameters.AddWithValue('@nv', [int]$nv)
        [void]$k.Parameters.AddWithValue('@hv', $rnd.Next(50001, 119000))
        $w = [Diagnostics.Stopwatch]::StartNew()
        try { [void]$k.ExecuteScalar(); $t += $w.Elapsed.TotalMilliseconds } catch { $loi += $_.Exception.InnerException.Number }
    }
    $c.Close(); return [pscustomobject]@{ T = $t; Loi = $loi }
}
function Pay($name, $workers, $extra) {
    $pool = [runspacefactory]::CreateRunspacePool(1, 20); $pool.Open(); $jobs = @()
    $w = [Diagnostics.Stopwatch]::StartNew()
    foreach ($i in 1..$workers) {
        $p = [powershell]::Create(); $p.RunspacePool = $pool
        [void]$p.AddScript($worker).AddArgument($cs).AddArgument([int]($Payments / $workers)).AddArgument($i * 97).AddArgument($nv)
        $jobs += @{ P = $p; H = $p.BeginInvoke() }
    }
    if ($extra) { & $extra }
    $res = $jobs | ForEach-Object { $_.P.EndInvoke($_.H); $_.P.Dispose() }
    $giay = $w.Elapsed.TotalSeconds; $pool.Close()
    $t = @($res | ForEach-Object { $_.T } | Sort-Object); $loi = @($res | ForEach-Object { $_.Loi } | Where-Object { $_ })
    $o = [pscustomobject]@{ TruongHop = $name; Quay = $workers; ThanhCong = $t.Count; Loi = ($loi | Group-Object | ForEach-Object { "$($_.Name)x$($_.Count)" }) -join ' '
        TrungViMs = [Math]::Round((Median $t), 1); P95Ms = [Math]::Round($t[[int][Math]::Floor(($t.Count - 1) * 0.95)], 1); HoaDonMoiGiay = [Math]::Round($t.Count / $giay, 1) }
    Write-Host ($o | Format-Table -AutoSize -HideTableHeaders | Out-String).Trim(); return $o
}
$tt = @()
try {
    [void](Run $cu)
    $tt += Pay 'cong-lai' 1; $tt += Pay 'cong-lai' $Workers
    [void](Run $ix)
    $tt += Pay 'cong-lai-co-index' 1; $tt += Pay 'cong-lai-co-index' $Workers
    [void](Run 'DROP INDEX IX_Thu_HoaDon ON dbo.HOA_DON'); [void](Run $moi)
    $tt += Pay 'cong-don' 1; $tt += Pay 'cong-don' $Workers
    # Job đầu năm chạy chồng lên thanh toán: làm sai số cũ trước để job thật sự phải sửa mọi hội viên có mua hàng.
    [void](Run "UPDATE dbo.HOI_VIEN SET TongChiTieu = 60000000, Hang = 'Platinum'")
    $script:jobMs = 0
    $tt += Pay 'cong-don-khi-job-dang-chay' $Workers { $j = [Diagnostics.Stopwatch]::StartNew(); [void](Run 'EXEC dbo.b_ResetHangDauNam'); $script:jobMs = $j.Elapsed.TotalMilliseconds }
    Write-Host "Job đầu năm: $([Math]::Round($script:jobMs)) ms"
} finally { $db.Close(); $db.Open(); [void](Run "$moi"); [void](Run 'DROP INDEX IF EXISTS IX_Thu_HoaDon ON dbo.HOA_DON') }
$lech = (Run "SELECT COUNT(*) FROM dbo.HOI_VIEN v LEFT JOIN (SELECT MaHV, SUM(IIF(YEAR(NgayLap) = YEAR(DATEADD(HOUR, 7, SYSUTCDATETIME())), TongTien, 0)) n, SUM(TongTien / 100000) d FROM dbo.HOA_DON GROUP BY MaHV) h ON h.MaHV = v.MaHV
    WHERE v.TongChiTieu <> ISNULL(h.n, 0) OR v.DiemTichLuy <> ISNULL(h.d, 0)")[0]
$ver = (Run "SELECT CONCAT(CONVERT(VARCHAR(50), SERVERPROPERTY('ProductVersion')), ' ', CONVERT(VARCHAR(80), SERVERPROPERTY('Edition')), ', compatibility ', (SELECT compatibility_level FROM sys.databases WHERE database_id = DB_ID()))")[0]
$db.Close()
$txt = "$(Get-Date -Format 'yyyy-MM-dd HH:mm') | SQL Server $ver`r`n" + ($rows | Format-Table -AutoSize | Out-String -Width 200) + ($tt | Format-Table -AutoSize | Out-String -Width 200) +
    "Job đầu năm: $([Math]::Round($script:jobMs)) ms`r`nSố hội viên lệch chi tiêu/điểm so với hóa đơn sau khi đo: $lech`r`n"
[IO.File]::WriteAllText("$out/ket-qua.txt", $txt, (New-Object Text.UTF8Encoding $false))
if ($lech -ne '0') { throw "Có $lech hội viên bị lệch" }
Write-Host 'Đối chiếu R11 sau khi đo: 0 lệch'
