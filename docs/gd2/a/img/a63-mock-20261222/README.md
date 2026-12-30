# Benchmark mock C — evidence 22/12/2026

Nguồn A: main 49c8d8e; A seed 20261222, reference 2026-12-22. C là mock 87.000 dòng mỗi bộ, không phải bàn giao Module C.

[Báo cáo](../../benchmark.md) · [200 mẫu/214 kiểm tra](results.json) · [37 hậu kiểm](validation.json) · [CSV](summary.csv) · [Biểu đồ](io-time-comparison.png) · [Metadata từng statement](plan-index.json)

Mỗi hàng chọn cây toán tử chính trong actual XML; các file XML khác giữ đủ statement của cùng lần gọi. Runtime n/a là không có counter, không phải 0. Ảnh dựng từ plan XML, không phải screenshot SSMS.

| Dataset | Workload | Biến thể | Ảnh | Actual XML |
|---|---|---|---|---|
| Realistic | A63_CURRENT | Without | [PNG](Realistic-Without-A63_CURRENT-actual.png) | [plan 1](Realistic-Without-A63_CURRENT-plan-1.sqlplan) |
| Realistic | A63_AT_DATE | Without | [PNG](Realistic-Without-A63_AT_DATE-actual.png) | [plan 1](Realistic-Without-A63_AT_DATE-plan-1.sqlplan) |
| Realistic | A63_MONTH_PT | Without | [PNG](Realistic-Without-A63_MONTH_PT-actual.png) | [plan 1](Realistic-Without-A63_MONTH_PT-plan-1.sqlplan); [plan 2](Realistic-Without-A63_MONTH_PT-plan-2.sqlplan); [plan 3](Realistic-Without-A63_MONTH_PT-plan-3.sqlplan); [plan 4](Realistic-Without-A63_MONTH_PT-plan-4.sqlplan); [plan 5](Realistic-Without-A63_MONTH_PT-plan-5.sqlplan); [plan 6](Realistic-Without-A63_MONTH_PT-plan-6.sqlplan) |
| Realistic | A63_MONTH_ALL | Without | [PNG](Realistic-Without-A63_MONTH_ALL-actual.png) | [plan 1](Realistic-Without-A63_MONTH_ALL-plan-1.sqlplan); [plan 2](Realistic-Without-A63_MONTH_ALL-plan-2.sqlplan); [plan 3](Realistic-Without-A63_MONTH_ALL-plan-3.sqlplan); [plan 4](Realistic-Without-A63_MONTH_ALL-plan-4.sqlplan); [plan 5](Realistic-Without-A63_MONTH_ALL-plan-5.sqlplan); [plan 6](Realistic-Without-A63_MONTH_ALL-plan-6.sqlplan) |
| Realistic | W_CLOSE_HISTORY | Without | [PNG](Realistic-Without-W_CLOSE_HISTORY-actual.png) | [plan 1](Realistic-Without-W_CLOSE_HISTORY-plan-1.sqlplan); [plan 2](Realistic-Without-W_CLOSE_HISTORY-plan-2.sqlplan) |
| Realistic | A63_CURRENT | With | [PNG](Realistic-With-A63_CURRENT-actual.png) | [plan 1](Realistic-With-A63_CURRENT-plan-1.sqlplan) |
| Realistic | A63_AT_DATE | With | [PNG](Realistic-With-A63_AT_DATE-actual.png) | [plan 1](Realistic-With-A63_AT_DATE-plan-1.sqlplan) |
| Realistic | A63_MONTH_PT | With | [PNG](Realistic-With-A63_MONTH_PT-actual.png) | [plan 1](Realistic-With-A63_MONTH_PT-plan-1.sqlplan); [plan 2](Realistic-With-A63_MONTH_PT-plan-2.sqlplan); [plan 3](Realistic-With-A63_MONTH_PT-plan-3.sqlplan); [plan 4](Realistic-With-A63_MONTH_PT-plan-4.sqlplan); [plan 5](Realistic-With-A63_MONTH_PT-plan-5.sqlplan); [plan 6](Realistic-With-A63_MONTH_PT-plan-6.sqlplan) |
| Realistic | A63_MONTH_ALL | With | [PNG](Realistic-With-A63_MONTH_ALL-actual.png) | [plan 1](Realistic-With-A63_MONTH_ALL-plan-1.sqlplan); [plan 2](Realistic-With-A63_MONTH_ALL-plan-2.sqlplan); [plan 3](Realistic-With-A63_MONTH_ALL-plan-3.sqlplan); [plan 4](Realistic-With-A63_MONTH_ALL-plan-4.sqlplan); [plan 5](Realistic-With-A63_MONTH_ALL-plan-5.sqlplan); [plan 6](Realistic-With-A63_MONTH_ALL-plan-6.sqlplan) |
| Realistic | W_CLOSE_HISTORY | With | [PNG](Realistic-With-W_CLOSE_HISTORY-actual.png) | [plan 1](Realistic-With-W_CLOSE_HISTORY-plan-1.sqlplan); [plan 2](Realistic-With-W_CLOSE_HISTORY-plan-2.sqlplan) |
| Large | A63_CURRENT | Without | [PNG](Large-Without-A63_CURRENT-actual.png) | [plan 1](Large-Without-A63_CURRENT-plan-1.sqlplan) |
| Large | A63_AT_DATE | Without | [PNG](Large-Without-A63_AT_DATE-actual.png) | [plan 1](Large-Without-A63_AT_DATE-plan-1.sqlplan) |
| Large | A63_MONTH_PT | Without | [PNG](Large-Without-A63_MONTH_PT-actual.png) | [plan 1](Large-Without-A63_MONTH_PT-plan-1.sqlplan); [plan 2](Large-Without-A63_MONTH_PT-plan-2.sqlplan); [plan 3](Large-Without-A63_MONTH_PT-plan-3.sqlplan); [plan 4](Large-Without-A63_MONTH_PT-plan-4.sqlplan); [plan 5](Large-Without-A63_MONTH_PT-plan-5.sqlplan); [plan 6](Large-Without-A63_MONTH_PT-plan-6.sqlplan) |
| Large | A63_MONTH_ALL | Without | [PNG](Large-Without-A63_MONTH_ALL-actual.png) | [plan 1](Large-Without-A63_MONTH_ALL-plan-1.sqlplan); [plan 2](Large-Without-A63_MONTH_ALL-plan-2.sqlplan); [plan 3](Large-Without-A63_MONTH_ALL-plan-3.sqlplan); [plan 4](Large-Without-A63_MONTH_ALL-plan-4.sqlplan); [plan 5](Large-Without-A63_MONTH_ALL-plan-5.sqlplan); [plan 6](Large-Without-A63_MONTH_ALL-plan-6.sqlplan) |
| Large | W_CLOSE_HISTORY | Without | [PNG](Large-Without-W_CLOSE_HISTORY-actual.png) | [plan 1](Large-Without-W_CLOSE_HISTORY-plan-1.sqlplan); [plan 2](Large-Without-W_CLOSE_HISTORY-plan-2.sqlplan) |
| Large | A63_CURRENT | With | [PNG](Large-With-A63_CURRENT-actual.png) | [plan 1](Large-With-A63_CURRENT-plan-1.sqlplan) |
| Large | A63_AT_DATE | With | [PNG](Large-With-A63_AT_DATE-actual.png) | [plan 1](Large-With-A63_AT_DATE-plan-1.sqlplan) |
| Large | A63_MONTH_PT | With | [PNG](Large-With-A63_MONTH_PT-actual.png) | [plan 1](Large-With-A63_MONTH_PT-plan-1.sqlplan); [plan 2](Large-With-A63_MONTH_PT-plan-2.sqlplan); [plan 3](Large-With-A63_MONTH_PT-plan-3.sqlplan); [plan 4](Large-With-A63_MONTH_PT-plan-4.sqlplan); [plan 5](Large-With-A63_MONTH_PT-plan-5.sqlplan); [plan 6](Large-With-A63_MONTH_PT-plan-6.sqlplan) |
| Large | A63_MONTH_ALL | With | [PNG](Large-With-A63_MONTH_ALL-actual.png) | [plan 1](Large-With-A63_MONTH_ALL-plan-1.sqlplan); [plan 2](Large-With-A63_MONTH_ALL-plan-2.sqlplan); [plan 3](Large-With-A63_MONTH_ALL-plan-3.sqlplan); [plan 4](Large-With-A63_MONTH_ALL-plan-4.sqlplan); [plan 5](Large-With-A63_MONTH_ALL-plan-5.sqlplan); [plan 6](Large-With-A63_MONTH_ALL-plan-6.sqlplan) |
| Large | W_CLOSE_HISTORY | With | [PNG](Large-With-W_CLOSE_HISTORY-actual.png) | [plan 1](Large-With-W_CLOSE_HISTORY-plan-1.sqlplan); [plan 2](Large-With-W_CLOSE_HISTORY-plan-2.sqlplan) |

## Sort spill trong actual plan

- Realistic Without: [warning PNG](Realistic-Without-detail-sort-spill.png).
- Realistic With: [warning PNG](Realistic-With-detail-sort-spill.png).
- Large Without: [warning PNG](Large-Without-detail-sort-spill.png).
- Large With: [warning PNG](Large-With-detail-sort-spill.png).

## Raw STATISTICS IO/TIME

200 file `.txt` tương ứng trường `Messages` của từng sample trong results.json. Tên file gồm dataset, block ABBA, biến thể, query và repetition. CPU/elapsed cuối là outer sp_executesql; không cộng các message con. Tất cả file raw/plan ở thư mục này đến từ lần chạy Complete=True.

`.gitattributes` trong folder này giữ nguyên bytes/newline XML và log gốc; log SQL có khoảng trắng cuối dòng do engine trả về. Chỉ tắt cảnh báo blank-at-eol cho các log sinh tự động, không áp dụng ngoại lệ này cho source SQL/PowerShell/Markdown.
