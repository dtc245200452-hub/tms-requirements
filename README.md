# TMS - Hệ thống Quản lý Đào tạo (ICTU)

## Thông tin dự án
- **Môn học:** Phân tích và Quản lý Yêu cầu (AMS331)
- **Sinh viên thực hiện:** Nguyễn Tuấn Đạt (`DTC245200452`) — Lớp `CNTT K23C`
- **Thời gian:** 12 tháng
- **Team:** 12 người (3 BA, 5 Dev, 2 QA, 1 PO, 1 RE Lead)
- **Mô hình:** Hybrid (upfront planning + Agile/Scrum)

## Cấu trúc quản lý yêu cầu

### Phân cấp yêu cầu
- **NEED** → Milestone + Epic issue (vd: `NEED-01`: Tự động hóa đăng ký môn)
- **FEAT** → Label `feature` + Epic issue
- **UC** → Issue với label `use-case`
- **SUPL** → Issue với label `non-functional` + label `FURPS-*`

### Trạng thái yêu cầu (GitHub Projects — 6 cột)
| Cột Projects | Ý nghĩa |
|---|---|
| `Backlog` | Chưa được ưu tiên cho sprint hiện tại |
| `In Analysis` | BA đang phân tích |
| `Specified` | Đã có acceptance criteria, sẵn sàng cho Dev |
| `In Development` | Developer đang code (có branch/PR liên kết) |
| `In Review` | QA đang test / PR đang được review |
| `Done` | Đã hoàn thành, đã merge và verify |

### Traceability
- Mỗi Epic `FEAT` chứa task list (`- [ ] #id`) liên kết đến các `UC` và `SUPL` con.
- Mỗi `UC` issue ghi rõ `FEAT ID:` và mention Epic `FEAT` cha.
- Mỗi PR (Pull Request) phải mention ít nhất 1 issue (`Closes #id`).
- Workflow `.github/workflows/check-traceability.yml` chạy định kỳ 9h sáng thứ Hai hàng tuần để phát hiện `UC` mồ côi chưa liên kết `FEAT`.

### Liên kết nhanh
- [Kanban Board](https://github.com/dtc245200452-hub/tms-requirements/projects/1)
- [Issue Templates](https://github.com/dtc245200452-hub/tms-requirements/issues/new/choose)
- [Traceability Matrix](https://github.com/dtc245200452-hub/tms-requirements/blob/main/docs/Traceability.md)
