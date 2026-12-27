# Đo 8 quầy thanh toán cùng lúc: cùng chi nhánh so với 8 chi nhánh khác nhau, có và không có bảng tổng hợp d_TheoNgay.
# Chạy sau d_benchmark.ps1, trên cùng database. Mỗi trường hợp 400 hóa đơn, chạy 2 lượt xen kẽ.
param([string]$Server = '.\SQLEXPRESS', [Parameter(Mandatory)][string]$Database)
$ErrorActionPreference = 'Stop'
if ($Database -notlike '*_D_Bench*') { throw 'Tên database đo phải chứa _D_Bench' }
$auth = if ($env:SQLCMDPASSWORD) { "User ID=$($env:SQLCMDUSER);Password=$($env:SQLCMDPASSWORD)" } else { 'Integrated Security=True' }
$cs = "Data Source=$Server;Initial Catalog=$Database;$auth;Encrypt=False;Max Pool Size=50"
function Q($s) { $c = New-Object Data.SqlClient.SqlConnection $cs; $c.Open(); $k = $c.CreateCommand(); $k.CommandTimeout = 120; $k.CommandText = $s; $r = $k.ExecuteScalar(); $c.Close(); return $r }
$nv = 1..8 | ForEach-Object { Q "SELECT TOP (1) MaNV FROM dbo.NHAN_VIEN WHERE MaCNHienTai = $_ AND ChucVu <> N'PT'" }
$worker = {
    param($cs, $nv, $i); $c = New-Object Data.SqlClient.SqlConnection $cs; $c.Open(); $t = @(); $loi = 0
    foreach ($n in 1..50) {
        $k = $c.CreateCommand(); $k.CommandTimeout = 60
        $k.CommandText = "DECLARE @m UNIQUEIDENTIFIER = NEWID(); EXEC dbo.d_ThanhToan @m, $nv, $(60000 + $i * 1000 + $n), 0, N'Thẻ', N'[{""MaHM"":1,""SoLuong"":1,""DonGia"":600000}]'"
        $w = [Diagnostics.Stopwatch]::StartNew(); try { [void]$k.ExecuteScalar(); $t += $w.Elapsed.TotalMilliseconds } catch { $loi++ }
    }
    $c.Close(); [pscustomobject]@{ T = $t; Loi = $loi }
}
function Pay($ten, $ds) {
    $pool = [runspacefactory]::CreateRunspacePool(1, 8); $pool.Open(); $w = [Diagnostics.Stopwatch]::StartNew()
    $jobs = foreach ($i in 0..7) { $p = [powershell]::Create(); $p.RunspacePool = $pool; [void]$p.AddScript($worker).AddArgument($cs).AddArgument($ds[$i]).AddArgument($i); @{ P = $p; H = $p.BeginInvoke() } }
    $r = $jobs | ForEach-Object { $_.P.EndInvoke($_.H) }; $s = $w.Elapsed.TotalSeconds; $pool.Close(); $t = @($r | ForEach-Object { $_.T } | Sort-Object)
    [pscustomobject]@{ TruongHop = $ten; ThanhCong = $t.Count; Loi = ($r | Measure-Object Loi -Sum).Sum; TrungViMs = [Math]::Round($t[[int]($t.Count / 2)], 1); P95Ms = [Math]::Round($t[[int]($t.Count * 0.95)], 1); HoaDonMoiGiay = [Math]::Round($t.Count / $s, 1) }
}
$cung = @($nv[0]) * 8; $tao = 'CREATE UNIQUE CLUSTERED INDEX CX_D_TheoNgay ON dbo.d_TheoNgay(MaCN,Ngay)'
[void](Pay 'lam nong' $nv); $kq = @()
$setOpt = 'SET ANSI_NULLS, ANSI_PADDING, ANSI_WARNINGS, ARITHABORT, CONCAT_NULL_YIELDS_NULL, QUOTED_IDENTIFIER ON; SET NUMERIC_ROUNDABORT OFF; '
foreach ($l in 1..2) {
    $kq += Pay "co-bang-tong-hop, cung chi nhanh (luot $l)" $cung
    $kq += Pay "co-bang-tong-hop, 8 chi nhanh (luot $l)" $nv
    [void](Q 'DROP INDEX CX_D_TheoNgay ON dbo.d_TheoNgay')
    try { $kq += Pay "khong-bang-tong-hop, cung chi nhanh (luot $l)" $cung; $kq += Pay "khong-bang-tong-hop, 8 chi nhanh (luot $l)" $nv }
    finally { [void](Q ($setOpt + $tao)) }
}
$txt = $kq | Format-Table -AutoSize | Out-String -Width 200
[IO.File]::WriteAllText((Join-Path (Get-Location) 'docs/gd2/d/img/ket-qua-dong-thoi.txt'), $txt, (New-Object Text.UTF8Encoding $false)); Write-Host $txt
