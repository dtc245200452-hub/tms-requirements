# Script thiết lập GitHub RM cho dự án TMS (Section 5.3)
param(
    [string]$Owner = "dtc245200452-hub",
    [string]$Repo = "tms-requirements"
)

# Ép UTF-8 cho toàn bộ pipeline giao tiếp với gh.exe trên Windows PowerShell 5.1
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[Console]::OutputEncoding = $utf8NoBom
[Console]::InputEncoding  = $utf8NoBom
$OutputEncoding = $utf8NoBom

$ErrorActionPreference = "Continue"

Write-Host "=== Kiểm tra xác thực GitHub CLI ===" -ForegroundColor Cyan
gh auth status 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "LỖI: Bạn chưa đăng nhập gh CLI." -ForegroundColor Red
    Write-Host "Hãy chạy lệnh sau rồi chạy lại script:" -ForegroundColor Yellow
    Write-Host "  gh auth login -s project,workflow" -ForegroundColor White
    exit 1
}

$FullRepo = "$Owner/$Repo"

Write-Host "=== 1. Tạo hoặc kiểm tra Repository $FullRepo ===" -ForegroundColor Cyan
gh repo view $FullRepo 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    $ErrorActionPreference = "Stop"
    gh repo create $FullRepo --public --description "Quản lý yêu cầu cho dự án Hệ thống Quản lý Đào tạo (TMS) — ICTU" --source . --remote origin --push
} else {
    $ErrorActionPreference = "Stop"
    Write-Host "Repository $FullRepo đã tồn tại. Đang đẩy code lên nhánh main..." -ForegroundColor Yellow
    git push -u origin main
}
$ErrorActionPreference = "Stop"

Write-Host "=== 2. Tạo bộ 21 Labels theo Bảng 5.5 ===" -ForegroundColor Cyan
$labels = @(
    @{ name="feature";        color="0E8A16"; desc="FEAT — Tính năng sản phẩm" },
    @{ name="use-case";       color="1D76DB"; desc="UC — Ca sử dụng" },
    @{ name="non-functional"; color="F9D0C4"; desc="SUPL — Yêu cầu phi chức năng" },
    @{ name="bug";            color="D73A4A"; desc="Bug report" },
    @{ name="change-request"; color="B60205"; desc="CR — Yêu cầu thay đổi" },

    @{ name="NEED-01";        color="0B2E59"; desc="Tự động hóa đăng ký môn" },
    @{ name="NEED-02";        color="0B2E59"; desc="Minh bạch thông tin đào tạo" },
    @{ name="NEED-03";        color="0B2E59"; desc="Cảnh báo học vụ sớm" },

    @{ name="P0-Critical";    color="B60205"; desc="Must-have, blocker" },
    @{ name="P1-High";        color="D93F0B"; desc="Must-have (nhưng không blocker)" },
    @{ name="P2-Medium";      color="FBCA04"; desc="Should-have" },
    @{ name="P3-Low";         color="0E8A16"; desc="Could-have / Nice-to-have" },

    @{ name="needs-analysis"; color="5319E7"; desc="Cần BA phân tích" },
    @{ name="ready-for-dev";  color="006B75"; desc="Đã sẵn sàng để dev code" },
    @{ name="in-progress";    color="FBCA04"; desc="Đang được thực hiện" },
    @{ name="blocked";        color="D73A4A"; desc="Bị chặn bởi dependency" },

    @{ name="FURPS-F";        color="BFDADC"; desc="Functionality" },
    @{ name="FURPS-U";        color="BFDADC"; desc="Usability" },
    @{ name="FURPS-R";        color="BFDADC"; desc="Reliability" },
    @{ name="FURPS-P";        color="BFDADC"; desc="Performance" },
    @{ name="FURPS-S";        color="BFDADC"; desc="Supportability" }
)

foreach ($lbl in $labels) {
    gh label create $lbl.name --repo $FullRepo --color $lbl.color --description $lbl.desc --force | Out-Null
}
Write-Host "Đã tạo/cập nhật 21 labels." -ForegroundColor Green

Write-Host "=== 3. Tạo 3 Milestones ===" -ForegroundColor Cyan
$milestones = @(
    @{ title="Phase 1 — MVP";      description="Tháng 1-4: NEED-01 + FEAT-01, FEAT-02, FEAT-04. UC cốt lõi: Đăng ký môn, Xếp TKB, Đăng nhập." },
    @{ title="Phase 2 — Enhanced"; description="Tháng 5-8: NEED-02 + FEAT-03. UC mở rộng: Tra cứu CTĐT, Xem lịch sử, Dashboard." },
    @{ title="Phase 3 — Advanced"; description="Tháng 9-12: NEED-03 + FEAT-05. UC nâng cao: Cảnh báo học vụ, Báo cáo phân tích, AI suggestions." }
)

$existingMilestones = gh api "repos/$FullRepo/milestones?state=all" | ConvertFrom-Json
foreach ($ms in $milestones) {
    $found = $existingMilestones | Where-Object { $_.title -eq $ms.title }
    if (-not $found) {
        $tmpJson = [System.IO.Path]::GetTempFileName()
        [System.IO.File]::WriteAllText($tmpJson, ($ms | ConvertTo-Json -Compress), $utf8NoBom)
        gh api "repos/$FullRepo/milestones" --method POST --input $tmpJson | Out-Null
        Remove-Item $tmpJson -Force
    }
}
Write-Host "Đã tạo 3 milestones." -ForegroundColor Green

function New-TmsIssue {
    param([string]$Title, [string]$Body, [string[]]$IssueLabels, [string]$Milestone)
    $labelArg = ($IssueLabels -join ",")
    $tmpBody = [System.IO.Path]::GetTempFileName()
    [System.IO.File]::WriteAllText($tmpBody, $Body, $utf8NoBom)
    $url = gh issue create --repo $FullRepo --title $Title --body-file $tmpBody --label $labelArg --milestone $Milestone
    Remove-Item $tmpBody -Force
    $num = [int]($url -split "/")[-1]
    Write-Host "  + Tạo Issue #$num : $Title" -ForegroundColor Gray
    return $num
}

function Set-TmsIssueBody {
    param([int]$Number, [string]$Body)
    $tmpBody = [System.IO.Path]::GetTempFileName()
    [System.IO.File]::WriteAllText($tmpBody, $Body, $utf8NoBom)
    gh issue edit $Number --repo $FullRepo --body-file $tmpBody | Out-Null
    Remove-Item $tmpBody -Force
}

Write-Host "=== 4. Tạo 11 Issues (2 NEED, 3 FEAT, 4 UC, 2 SUPL) ===" -ForegroundColor Cyan

$n1 = New-TmsIssue -Title "[NEED-01] Tự động hóa đăng ký môn học" -Milestone "Phase 1 — MVP" -IssueLabels @("NEED-01","P0-Critical","in-progress") -Body @"
## Mô tả NEED
Giảm thời gian xử lý đăng ký môn học từ 5 ngày xuống dưới 1 ngày; giảm tỉ lệ sai sót từ 3% xuống dưới 0.1%.

## Các FEAT liên quan (Task List)
(Đang cập nhật liên kết...)
"@

$n2 = New-TmsIssue -Title "[NEED-02] Minh bạch thông tin đào tạo" -Milestone "Phase 2 — Enhanced" -IssueLabels @("NEED-02","P1-High","needs-analysis") -Body @"
## Mô tả NEED
Cho phép sinh viên, giảng viên và phụ huynh tra cứu chương trình đào tạo, lịch học và tiến độ tích lũy tín chỉ theo thời gian thực.

## Các FEAT liên quan (Task List)
(Đang cập nhật liên kết...)
"@

$f1 = New-TmsIssue -Title "[FEAT] FEAT-01: Đăng ký môn học trực tuyến" -Milestone "Phase 1 — MVP" -IssueLabels @("feature","NEED-01","P0-Critical","ready-for-dev") -Body @"
## NEED liên quan
- NEED ID: NEED-01 (#$n1)
- Mô tả NEED: Tự động hóa đăng ký môn học, giảm thời gian từ 5 ngày xuống < 1 ngày.

## Mô tả FEAT
Cho phép sinh viên chọn môn từ danh sách môn được mở. Hệ thống tự động kiểm tra điều kiện tiên quyết, sĩ số và lịch trùng trước khi xác nhận đăng ký.

## Stakeholder được hưởng lợi
- Sinh viên (primary)
- Phòng Đào tạo (secondary)

## Tiêu chí chấp nhận (Acceptance Criteria)
- [x] Sinh viên xem được danh sách lớp học phần mở theo kỳ
- [x] Hệ thống kiểm tra tự động tiên quyết, sĩ số và trùng lịch

## Phân loại Kano
Performance — càng mượt, càng nhanh, sinh viên càng hài lòng.

## Phụ thuộc (Dependencies)
- Phụ thuộc vào FEAT-04: Quản lý danh mục môn học
"@

$f2 = New-TmsIssue -Title "[FEAT] FEAT-02: Xếp thời khóa biểu tự động" -Milestone "Phase 1 — MVP" -IssueLabels @("feature","NEED-01","P1-High","needs-analysis") -Body @"
## NEED liên quan
- NEED ID: NEED-01 (#$n1)
- Mô tả NEED: Tự động hóa đăng ký môn học và tối ưu lịch học.

## Mô tả FEAT
Tự động sinh thời khóa biểu cá nhân cho sinh viên sau khi đăng ký thành công và cảnh báo khi có xung đột phòng học/giảng viên.

## Stakeholder được hưởng lợi
- Sinh viên, Giảng viên, Phòng Đào tạo

## Tiêu chí chấp nhận (Acceptance Criteria)
- [ ] Hiển thị TKB cá nhân theo tuần và theo học kỳ

## Phân loại Kano
Performance
"@

$f3 = New-TmsIssue -Title "[FEAT] FEAT-03: Tra cứu chương trình đào tạo" -Milestone "Phase 2 — Enhanced" -IssueLabels @("feature","NEED-02","P2-Medium","needs-analysis") -Body @"
## NEED liên quan
- NEED ID: NEED-02 (#$n2)
- Mô tả NEED: Minh bạch thông tin đào tạo.

## Mô tả FEAT
Cho phép sinh viên tra cứu khung chương trình đào tạo, môn tiên quyết và số tín chỉ còn thiếu để tốt nghiệp.

## Stakeholder được hưởng lợi
- Sinh viên, Cố vấn học tập

## Phân loại Kano
Basic
"@

$uc1 = New-TmsIssue -Title "[UC] UC-DK-01: Sinh viên đăng ký môn học" -Milestone "Phase 1 — MVP" -IssueLabels @("use-case","NEED-01","P0-Critical","ready-for-dev") -Body @"
## User Story
**Là một** sinh viên,
**tôi muốn** chọn môn học từ danh sách môn được mở và đăng ký,
**để** tôi có thể hoàn thành việc đăng ký môn học cho học kỳ mà không cần đến phòng đào tạo.

## FEAT liên quan
- FEAT ID: FEAT-01 (#$f1)

## Acceptance Criteria
- [ ] Given sinh viên đã đăng nhập, When mở trang đăng ký môn, Then xem được danh sách môn mở và sĩ số còn trống
- [ ] Given đủ điều kiện tiên quyết và không trùng lịch, When nhấn Đăng ký, Then hệ thống xác nhận thành công và trừ sĩ số
- [ ] Given hết chỗ hoặc thiếu tiên quyết, When nhấn Đăng ký, Then hiển thị lý do từ chối cụ thể
- [ ] Sau khi đăng ký thành công, email xác nhận được gửi trong 5 phút

## Main Flow (Happy Path)
1. Sinh viên chọn "Đăng ký môn học"
2. Hệ thống hiển thị danh sách môn được mở
3. Sinh viên chọn môn và nhấn "Đăng ký"
4. Hệ thống kiểm tra tất cả điều kiện
5. Hệ thống xác nhận đăng ký thành công và gửi email

## Exception Flows
1. **Không đủ điều kiện tiên quyết:** Hiển thị thông báo cụ thể
2. **Trùng lịch:** Đề xuất lớp học phần khác (nếu có)
3. **Hết chỗ:** Đề xuất đưa vào danh sách chờ

## Special Requirements (FURPS+)
- Xem SUPL-P-01 và SUPL-R-01
"@

$uc2 = New-TmsIssue -Title "[UC] UC-DK-02: Sinh viên hủy đăng ký môn học" -Milestone "Phase 1 — MVP" -IssueLabels @("use-case","NEED-01","P1-High","in-progress") -Body @"
## User Story
**Là một** sinh viên,
**tôi muốn** hủy học phần đã đăng ký trong thời gian cho phép,
**để** điều chỉnh kế hoạch học tập và nhường chỗ cho sinh viên khác.

## FEAT liên quan
- FEAT ID: FEAT-01 (#$f1)

## Acceptance Criteria
- [ ] Given đang trong hạn điều chỉnh đăng ký, When sinh viên nhấn Hủy môn, Then hệ thống hoàn trả 1 chỗ trống vào sĩ số lớp
- [ ] Given đã hết hạn rút môn, When nhấn Hủy, Then hệ thống từ chối và thông báo quy định
"@

$uc3 = New-TmsIssue -Title "[UC] UC-DK-03: Xem lịch sử đăng ký môn học" -Milestone "Phase 1 — MVP" -IssueLabels @("use-case","NEED-01","P2-Medium") -Body @"
## User Story
**Là một** sinh viên,
**tôi muốn** xem lại lịch sử các lần đăng ký/hủy môn học theo từng học kỳ,
**để** đối chiếu khi có thắc mắc về học phí hoặc tín chỉ.

## FEAT liên quan
- FEAT ID: FEAT-01 (#$f1)

## Acceptance Criteria
- [x] Hiển thị đầy đủ mã môn, thời gian thao tác, trạng thái (Thành công / Đã hủy)
"@
gh issue close $uc3 --repo $FullRepo | Out-Null

$uc4 = New-TmsIssue -Title "[UC] UC-TKB-01: Xem thời khóa biểu cá nhân" -Milestone "Phase 1 — MVP" -IssueLabels @("use-case","NEED-01","P1-High","in-progress") -Body @"
## User Story
**Là một** sinh viên,
**tôi muốn** xem thời khóa biểu cá nhân theo tuần và phòng học,
**để** chủ động sắp xếp lịch học trên lớp.

## FEAT liên quan
- FEAT ID: FEAT-02 (#$f2)

## Acceptance Criteria
- [ ] Hiển thị lịch học theo thứ, tiết, giảng đường và tên giảng viên
"@

$supl1 = New-TmsIssue -Title "[SUPL] SUPL-P-01: Hiệu năng — phản hồi <= 2s với 5.000 CCU" -Milestone "Phase 1 — MVP" -IssueLabels @("non-functional","FURPS-P","NEED-01","P0-Critical","ready-for-dev") -Body @"
## Loại SUPL
Performance (FURPS-P)

## FEAT liên quan
- FEAT-01 (#$f1): Đăng ký môn học trực tuyến
- FEAT-02 (#$f2): Xếp thời khóa biểu tự động

## Mô tả
Hệ thống phải phản hồi trong <= 2 giây với tối đa 5.000 người dùng đồng thời trong giờ cao điểm đăng ký môn học.

## Acceptance Criteria
- [ ] Performance test với JMeter: 5.000 CCU, thời gian phản hồi trung bình <= 2s, P95 <= 3s
"@

$supl2 = New-TmsIssue -Title "[SUPL] SUPL-R-01: Độ tin cậy — Uptime 99.9% trong kỳ đăng ký" -Milestone "Phase 1 — MVP" -IssueLabels @("non-functional","FURPS-R","NEED-01","P1-High","needs-analysis") -Body @"
## Loại SUPL
Reliability (FURPS-R)

## FEAT liên quan
- FEAT-01 (#$f1): Đăng ký môn học trực tuyến

## Mô tả
Đảm bảo tính sẵn sàng >= 99.9% trong suốt 2 tuần cao điểm đăng ký học phần, không mất dữ liệu giao dịch khi có sự cố đột ngột.

## Acceptance Criteria
- [ ] Cơ chế retry/outbox đảm bảo không mất đơn đăng ký khi broker gián đoạn
"@

Write-Host "=== 5. Cập nhật Task List Traceability trên Epic NEED & FEAT ===" -ForegroundColor Cyan
Set-TmsIssueBody -Number $n1 -Body @"
## Mô tả NEED
Giảm thời gian xử lý đăng ký môn học từ 5 ngày xuống dưới 1 ngày; giảm tỉ lệ sai sót từ 3% xuống dưới 0.1%.

## Các FEAT liên quan (Task List)
- [ ] #$f1 FEAT-01: Đăng ký môn học trực tuyến
- [ ] #$f2 FEAT-02: Xếp thời khóa biểu tự động
"@

Set-TmsIssueBody -Number $n2 -Body @"
## Mô tả NEED
Cho phép sinh viên, giảng viên và phụ huynh tra cứu chương trình đào tạo, lịch học và tiến độ tích lũy tín chỉ theo thời gian thực.

## Các FEAT liên quan (Task List)
- [ ] #$f3 FEAT-03: Tra cứu chương trình đào tạo
"@

Set-TmsIssueBody -Number $f1 -Body @"
## NEED liên quan
- NEED ID: NEED-01 (#$n1)

## Các UC & SUPL trong FEAT này (Task List)
- [ ] #$uc1 UC-DK-01: Sinh viên đăng ký môn học
- [ ] #$uc2 UC-DK-02: Sinh viên hủy đăng ký môn học
- [x] #$uc3 UC-DK-03: Xem lịch sử đăng ký môn học
- [ ] #$supl1 SUPL-P-01: Hiệu năng <= 2s với 5.000 CCU
- [ ] #$supl2 SUPL-R-01: Uptime 99.9%

## Phân loại Kano
Performance — càng mượt, càng nhanh, sinh viên càng hài lòng.
"@

Set-TmsIssueBody -Number $f2 -Body @"
## NEED liên quan
- NEED ID: NEED-01 (#$n1)

## Các UC trong FEAT này (Task List)
- [ ] #$uc4 UC-TKB-01: Xem thời khóa biểu cá nhân

## Phân loại Kano
Performance
"@

Write-Host "=== 6. Thiết lập GitHub Project Kanban 6 cột ===" -ForegroundColor Cyan
$projList = gh project list --owner $Owner --format json | ConvertFrom-Json
$existingProj = $projList.projects | Where-Object { $_.title -eq "TMS — Requirement Tracker" } | Select-Object -First 1
if ($existingProj) {
    $projNum = $existingProj.number
    $projId  = $existingProj.id
    Write-Host "Sử dụng Project #$projNum ($projId)" -ForegroundColor Yellow
} else {
    $projJson = gh project create --owner $Owner --title "TMS — Requirement Tracker" --format json | ConvertFrom-Json
    $projNum = $projJson.number
    $projId  = $projJson.id
    Write-Host "Đã tạo Project #$projNum ($projId)" -ForegroundColor Green
}

gh project link $projNum --owner $Owner --repo $FullRepo 2>&1 | Out-Null

$fieldsJson = gh project field-list $projNum --owner $Owner --format json | ConvertFrom-Json
$statusField = $fieldsJson.fields | Where-Object { $_.name -eq "Status" }
$statusFieldId = $statusField.id

$gqlPayload = @{
    query = 'mutation($fieldId: ID!) { updateProjectV2Field(input: { fieldId: $fieldId, singleSelectOptions: [ { name: "Backlog", color: GRAY, description: "Chưa được ưu tiên cho sprint hiện tại" }, { name: "In Analysis", color: PURPLE, description: "BA đang phân tích" }, { name: "Specified", color: BLUE, description: "Đã có acceptance criteria, sẵn sàng cho Dev" }, { name: "In Development", color: YELLOW, description: "Developer đang code" }, { name: "In Review", color: ORANGE, description: "QA đang test / PR đang review" }, { name: "Done", color: GREEN, description: "Đã hoàn thành, đã merge và verify" } ] }) { projectV2Field { ... on ProjectV2SingleSelectField { id options { id name } } } } }'
    variables = @{ fieldId = $statusFieldId }
} | ConvertTo-Json -Depth 5 -Compress

$tmpGql = [System.IO.Path]::GetTempFileName()
[System.IO.File]::WriteAllText($tmpGql, $gqlPayload, $utf8NoBom)
$updatedField = gh api graphql --input $tmpGql | ConvertFrom-Json
Remove-Item $tmpGql -Force

$optMap = @{}
foreach ($opt in $updatedField.data.updateProjectV2Field.projectV2Field.options) {
    $optMap[$opt.name] = $opt.id
}

$itemTargets = @(
    @{ num=$n1;    col="In Development" },
    @{ num=$n2;    col="Backlog" },
    @{ num=$f1;    col="Specified" },
    @{ num=$f2;    col="In Analysis" },
    @{ num=$f3;    col="Backlog" },
    @{ num=$uc1;   col="Specified" },
    @{ num=$uc2;   col="In Development" },
    @{ num=$uc3;   col="Done" },
    @{ num=$uc4;   col="In Review" },
    @{ num=$supl1; col="Specified" },
    @{ num=$supl2; col="In Analysis" }
)

foreach ($t in $itemTargets) {
    $issueUrl = "https://github.com/$FullRepo/issues/$($t.num)"
    $added = gh project item-add $projNum --owner $Owner --url $issueUrl --format json | ConvertFrom-Json
    $itemId = $added.id
    $optId = $optMap[$t.col]
    gh project item-edit --id $itemId --project-id $projId --field-id $statusFieldId --single-select-option-id $optId | Out-Null
    Write-Host "  -> Issue #$($t.num) => Cột '$($t.col)'" -ForegroundColor Gray
}

Write-Host ""
Write-Host "HOÀN TẤT THIẾT LẬP GITHUB RM CHO TMS!" -ForegroundColor Green
Write-Host "URL Repo   : https://github.com/$FullRepo" -ForegroundColor White
Write-Host "URL Project: https://github.com/users/$Owner/projects/$projNum" -ForegroundColor White
