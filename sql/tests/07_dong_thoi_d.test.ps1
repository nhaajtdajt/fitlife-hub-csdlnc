# Hai sản phẩm, 8 quầy cùng bán, nửa số quầy ghi giỏ hàng theo thứ tự ngược: không được bán quá 100 cái, không được deadlock.
# Chạy sau 06_module_d.test.sql, trên cùng database FitLife_D_Test.
param([string]$Server='.\SQLEXPRESS',[string]$Database='FitLife_D_Test')
$ErrorActionPreference='Stop'
if($Database -notlike 'FitLife_D_Test*'){throw 'Chỉ chạy trên database FitLife_D_Test*'}
$auth=if($env:SQLCMDPASSWORD){"User ID=$($env:SQLCMDUSER);Password=$($env:SQLCMDPASSWORD)"}else{'Integrated Security=True'}
$cs="Data Source=$Server;Initial Catalog=$Database;$auth;Encrypt=False"
function Q($s){$c=New-Object Data.SqlClient.SqlConnection $cs;$c.Open();$k=$c.CreateCommand();$k.CommandText=$s;$r=$k.ExecuteScalar();$c.Close();$r}
[void](Q "UPDATE dbo.TON_KHO SET SoLuongTon=100 WHERE MaCN=1 AND MaHM=2; EXEC dbo.d_Kho 1,3,'open',1000")
[void](Q "INSERT dbo.HOI_VIEN(HoTen,SDT,CCCD,GioiTinh,NgaySinh,NgayDangKy,MaCN) SELECT N'x',CONCAT('09',RIGHT(CONCAT('0000000',value),8)),CONCAT('1',RIGHT(CONCAT('0000000000',value),11)),N'Nam','20000101','20260101',1 FROM GENERATE_SERIES(1,8)")
$w={param($cs,$i);$c=New-Object Data.SqlClient.SqlConnection $cs;$c.Open();$ok=0;$e=@()
 foreach($n in 1..40){$k=$c.CreateCommand();$a='{"MaHM":2,"SoLuong":1,"DonGia":85000}';$b='{"MaHM":3,"SoLuong":1,"DonGia":320000}'
 $g=if($i%2){"[$a,$b]"}else{"[$b,$a]"};$k.CommandText="DECLARE @k UNIQUEIDENTIFIER=NEWID(); EXEC dbo.d_ThanhToan @k,1,$($i+1),0,N'Thẻ',N'$g'"
 try{[void]$k.ExecuteScalar();$ok++}catch{$e+=$_.Exception.InnerException.Number}};$c.Close();"$ok|$($e -join ',')"}
$p=[runspacefactory]::CreateRunspacePool(1,8);$p.Open();$j=1..8|%{$s=[powershell]::Create();$s.RunspacePool=$p;[void]$s.AddScript($w).AddArgument($cs).AddArgument($_);@{S=$s;H=$s.BeginInvoke()}}
$r=$j|%{$_.S.EndInvoke($_.H)}
$ok=(($r|%{[int]($_.Split('|')[0])})|measure -Sum).Sum
$loi=(($r|%{$_.Split('|')[1].Split(',')})|?{$_}|group|%{"$($_.Name)x$($_.Count)"}) -join ' '
$ton=Q "SELECT STRING_AGG(SoLuongTon,',') WITHIN GROUP(ORDER BY MaHM) FROM dbo.TON_KHO WHERE MaCN=1"
"Thành công: $ok; lỗi: $loi; tồn còn lại: $ton"
if($ok -ne 100 -or $loi -ne '51009x220' -or $ton -ne '0,900'){throw 'SAI: mong 100 thành công, 220 lần hết hàng, tồn 0,900'}
'DAT'
