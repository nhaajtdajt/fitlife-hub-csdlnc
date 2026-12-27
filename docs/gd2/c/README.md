# GĐ2 · Module C trên SQL Server 2022

[Phân tích C1–C3](kich-ban.md) · [Giải pháp và kết quả](giai-phap.md) · [Báo cáo C](../../bao-cao/c.md) · [#82](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/82)

[Tra quyền dưới 50 ms với 10.001 mã cùng đến, script 07 và giới hạn phép đo](nfr.md)

## Chạy thử độc lập từ gốc repository

Cần Docker, Python 3.13 và image SQL Server 2022 amd64. Trên Apple Silicon, Docker cần chạy được image amd64. Chỉ mở cổng localhost ngẫu nhiên. Dùng container riêng, tên mặc định bên dưới chưa được sử dụng. Nếu đã có container thử, dùng `docker start fitlife-c-test` thay cho lệnh tạo.

```sh
docker run -d --platform linux/amd64 --name fitlife-c-test \
  -e ACCEPT_EULA=Y -e MSSQL_PID=Developer \
  -e MSSQL_SA_PASSWORD="$(openssl rand -hex 20)Aa1!" \
  -p 127.0.0.1::1433 mcr.microsoft.com/mssql/server:2022-latest
docker logs fitlife-c-test
# Đợi SQL Server báo sẵn sàng nhận kết nối
python3.13 -m venv /tmp/fitlife-c-env
/tmp/fitlife-c-env/bin/pip install pymssql==2.4.8
/tmp/fitlife-c-env/bin/python -u sql/tests/c/run.py
# Tùy chọn, cần Graphviz dot để dựng lại PNG từ XML
python3 sql/tests/c/render.py
```

[run.py](../../../sql/tests/c/run.py) dùng tài khoản quản trị của container để tạo DB TestC có hậu tố ngẫu nhiên, dọn DB trong finally và chạy hai lượt tách biệt. Lượt chức năng đổi đồng hồ C_Now trong DB thử để kiểm tra đúng biên. Lượt benchmark dùng 08:00 ngày 15/12/2026, cập nhật metrics.json và các file sqlplan. Nếu lưu lần đo mới, cập nhật cả ảnh, log và bảng so sánh. Không chạy Python với tùy chọn -O vì kiểm thử dùng assert.

[fixture.sql](../../../sql/tests/c/fixture.sql) mô phỏng 6 bảng ngoài C với 12 chi nhánh, 520 PT, 10.000 hội viên, 20.005 gói và index theo hội viên của B. [seed.sql](../../../sql/tests/c/seed.sql) chọn mã từ dữ liệu hiện có, yêu cầu 7.000 hội viên có gói PT đủ 10 buổi, 7.000 khung hợp lệ mỗi ngày trong 10 ngày và 1.000 gói Gym đủ hạn 70 ngày. Chỉ chạy trên bản sao benchmark có bảng C trống vì script trừ số buổi tương ứng với lịch hoàn thành. Dữ liệu tổng hợp phục vụ đo truy vấn, không phản ánh phân phối sử dụng thực tế. DBCC CHECKCONSTRAINTS kiểm tra sau seed. Không đưa fixture vào CSDL nhóm.

## Bộ lớn và kiểm thử C/D

[Kết quả kiểm chứng NFR](benchmark.md) · [Dữ liệu gốc và actual plans](img/large/)

Bộ lớn dùng một DB riêng còn lưu sau khi chạy. Để xem dữ liệu đã sinh trên máy, mở container fitlife-c-test đã có và chạy truy vấn sau. Lệnh dùng mật khẩu bên trong container.

```sh
docker exec fitlife-c-test sh -c 'SQLCMDPASSWORD="$MSSQL_SA_PASSWORD" /opt/mssql-tools18/bin/sqlcmd -S localhost -C -U sa -Q "SELECT name FROM sys.databases WHERE database_id > 4"'
```

Để chạy lại từ gốc repo, đặt LAB bằng tên DB đã có. Nếu muốn tạo mới và đo lại các plan, chạy `python large.py` trong môi trường bên dưới trước khi đặt LAB, lấy tên ở dòng đầu. Từng lần tạo mới dùng thêm dung lượng đĩa. Các script ghi đè số đo tương ứng. Chạy tuần tự, không dùng DB nhóm.

```sh
source /tmp/fitlife-c-env/bin/activate
cd sql/tests/c
LAB=FitLifeC_Lab_7f815e28c5
python stress.py "$LAB"
python burst.py "$LAB"
python check_cd.py
python -c 'import sys; from check_cd import compare_large; compare_large(sys.argv[1])' "$LAB"
python render.py --large
python report.py
```

`stress.py` ghi log thật, đối chiếu rồi dọn đúng phiên mang mã thử và hoàn lại vé mẫu. `burst.py` nạp lại thủ tục cổng và quyền trong lab, sau đó cố định C_Now lúc 19:00. Không dùng đồng hồ lab để thử quét vào/ra liên tiếp cùng lúc. `check_cd.py` cần có commit 636e209 của nhánh D trong Git và sqlcmd trong container. Chương trình dùng DB tạm khác, không checkout nhánh D.

## Ghép với nhóm

Đã chạy trên SQL Server 2022, compatibility 160, với DDL, thủ tục và dữ liệu A/B/D của main tại 4dceecc. Từ gốc repo, dùng DB thử trống tên FitLife_A59_* đúng theo điều kiện seed A. Ví dụ với xác thực tích hợp, thay thông tin kết nối theo máy.

```sh
sqlcmd -S localhost -E -I -b -d FitLife_A59_Test -i sql/install_gd2.sql
sqlcmd -S localhost -E -I -b -d FitLife_A59_Test -i sql/tests/c/team_seed.sql
sqlcmd -S localhost -E -I -b -d FitLife_A59_Test -i sql/tests/c/team_check.sql
```

- [Bộ cài](../../../sql/install_gd2.sql) gọi [script tạo 13 bảng](../../../sql/create_tables.sql) rồi tạo thủ tục, index và quyền A–D. Nếu chỉ cần bảng, dùng create_tables.sql thay cho bộ cài. Không chạy cả hai trên cùng DB.
- [Seed nhóm](../../../sql/tests/c/team_seed.sql) dùng dữ liệu chính thức A, B và kho D. Chọn 3.500 hội viên có gói PT đủ 20 buổi, mỗi ngày một lịch trong 20 ngày. Nạp 70.100 phiên, 70.000 lịch và 70.000 đánh giá. Script thay đổi số buổi của gói. Chỉ chạy trên DB thử mới. Không dùng d_setup.sql, d_mock_check_in.sql hay fixture.sql trên DB này. Bộ thử này không sinh 511.000 hóa đơn benchmark riêng của B/D.
- [Kiểm tra ghép](../../../sql/tests/c/team_check.sql) tạo giao dịch thử D → B, xác thực QR và ghi log C, đặt lịch, kiểm tra A từ chối điều chuyển vướng lịch, hủy và đối chiếu 24 mốc lấp đầy D. [Log thực thi](team-check.txt). Kết quả NFR ở trên đo riêng trên lab, chưa đo lại với toàn bộ tải nhóm.
- C_Dat, C_Huy, C_HoanThanh cùng dùng [khóa giao dịch PT của A](../a/protocol-a-c.md). Quyền C_Operator và C_Job chỉ gọi thủ tục, không cấp DML trực tiếp. Giữ SET options như 07_gate_fast_c.sql khi ghi, cấu hình lịch gọi [jobs_c.sql](../../../sql/jobs_c.sql) mỗi phút khi triển khai và kiểm tra CanDoiSoatThangCu. Máy thử chưa bật lịch nền.
- B và D dùng chung sp_CapNhatDiemHang với tham số MaHD. Khi triển khai, cấu hình giờ máy chủ theo Việt Nam vì B/D dùng SYSDATETIME và A/C dùng giờ Việt Nam.

## Ví dụ gọi sau khi có dữ liệu

Các mã dưới đây chỉ minh họa theo fixture. Ngày đặt phải ở tương lai và trong hạn gói.

```sql
EXEC dbo.C_TraQuyen @MaGHV=1;
EXEC dbo.C_Vao @MaGHV=1,@MaCN=1,@ThietBi=N'Cổng 1';
EXEC dbo.C_HienDien @MaCN=1;
EXEC dbo.C_Ra @MaGHV=1,@ThietBi=N'Cổng 2';
EXEC dbo.C_LichTrong @MaCN=1,@Ngay='20261219',@MaNV=2;
EXEC dbo.C_Dat @MaHV=1,@MaNV=2,@MaCN=1,@Ngay='20261219',@Gio='10:00';
EXEC dbo.C_LichSu @Tu='20261201',@Den='20261231',@MaHV=1;
EXEC dbo.C_HieuSuat @MaCN=1,@Tu='20261201',@Den='20261231';
```

Tra quyền trả LyDo NULL khi hợp lệ. C_Vao kiểm tra lại trong giao dịch. C_Dat trả MaLH và MaGHV. Dùng MaLH thực tế để gọi C_Huy trước giờ tập ít nhất 2 giờ hoặc C_DanhGia sau hoàn thành. C_LichSu theo hội viên trả hai tập kết quả, theo PT chỉ trả lịch. C_HieuSuat trả NULL ở DiemTB nếu chưa có đánh giá.
