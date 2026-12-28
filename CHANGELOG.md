# ReadBible2026 변경 이력

버전 체계: `ver.major.minor.yymmdd.HH24mi`
- major: 사용자 요청 시만 변경
- minor: 기능 추가/개선 배포마다 +1 (오류 수정은 유지)
- yymmdd.HH24mi: 배포 일시 (KST, 24시간제)

---
## ver.4.13.261228.1130
- improve: 시즌·플랜 상태 관리 UI 정리 및 활성(`ACTIVE`) 항목 전용 선택 제한
  - `admin.html`: 시즌 목록 카드의 즉시 상태 변경 드롭다운 제거(수정 화면 안에서만 변경하도록 정리), 플랜 관리에 상태(`ACTIVE`/`READONLY`/`CLOSED`) 배지 표시 및 신규 등록·정보 수정 시 상태 변경 기능 추가
  - `group-edit.html`: 그룹 생성·설정 시 플랜 선택 목록에 `ACTIVE` 플랜만 할당 가능하도록 필터링(기존 그룹이 비활성 플랜을 사용 중이면 현재 플랜 유지 표시)
  - `season.html`: 시즌 선택 화면에 `ACTIVE` 시즌만 표시·선택 가능하도록 제한

## ver.4.12.261228.1120
- feat: 시즌 상태(`ACTIVE` / `READONLY` / `CLOSED`) 관리 및 과거 시즌 보호 기능 추가
  - `supabase_migration_season_status.sql`: `COMM_CODE.status` 컬럼(`ACTIVE`·`READONLY`·`CLOSED`, 기본값 `ACTIVE`) 및 비활성 시즌(`READONLY`/`CLOSED`)에 대한 `groups`·`users`·`records` DB 쓰기 차단 트리거 추가
  - `season-status.js`: 공통 시즌 상태 검증·UI 헬퍼 신설 (`READONLY` 상단 배너 및 세션 1회 안내 팝업, `CLOSED` 시즌 종료 안내 및 진행 중인 새 시즌 이동 링크 표시)
  - 전 사용자 화면(`home.html`, `index.html`, `record.html`, `bible.html`, `edit.html`, `group-edit.html`): `READONLY` 시 신규 그룹/사용자 등록·체크박스 저장·스크롤 자동 완료·프로필/그룹 수정·삭제 비활성화(성경 본문 읽기 및 버전 임시 전환은 허용), `CLOSED` 시 전용 마감 안내 화면 표시
  - `admin.html`, `season.html`: 시즌 상태 배지 표시 및 관리자 화면에서 시즌 추가·수정·원클릭 상태 전환 지원

## ver.4.11.261216.1711
- perf: `index.html` 초기 응답 속도 및 탭 전환 속도 개선
  - `supabase_migration_index_perf_get_stats_v4.sql`: `plans(plan_set_cd, date) INCLUDE (book)` 및 `records(user_id, plan_id) INCLUDE (updated_at) WHERE completed = true` 커버링 인덱스 추가, `get_stats_v3` 최적화, `ALL`/`OT`/`NT` 3개 탭 통계를 1회 호출로 통합 반환하는 `get_stats_v4` RPC 신설
  - `index.html`: 불필요한 `await loadGroupInfo()` 직렬 대기 및 중복 `groups` 조회 제거, `get_stats_v4` 기반 클라이언트 캐싱으로 `전체`/`구약`/`신약` 탭 전환 시 네트워크 요청 없이 즉시 렌더링, `preconnect` 및 `chart.js defer` 적용

## ver.4.10.261216.1620
- refactor: 신규 그룹 생성을 그룹 설정 화면(`group-edit.html`)으로 통합 재사용
  - `home.html`: 중복 생성 모달 제거, `+ 신규 그룹` 클릭 시 `group-edit.html?ministry=...&mode=create`로 이동
  - `group-edit.html`: 생성 모드 지원(플랜 선택 및 실시간 상세 정보 미리보기 동일 제공, 생성 후 링크 복사 팝업 표시)

## ver.4.10.261216.1612
- feat: 그룹 설정 화면(`group-edit.html`)에서 읽기 계획(플랜) 변경 기능 추가
  - 플랜 선택 드롭다운 및 실시간 플랜 상세(기간·총 장 수·구약/신약 분량·설명) 미리보기 제공
  - 소속 사용자의 완료 기록이 있을 경우 기존 기록(`updated_at` 유지) 이전 또는 초기화 선택 모달 제공
- chore: 그룹 생성(`home.html`) 및 그룹 삭제(`group-edit.html`) 시 관리자 암호 입력 제거 (소프트 삭제 적용)

## ver.4.9.261216.0930
- feat: 그룹 설정 화면(`group-edit.html`)에 그룹의 읽기 계획 정보(읽기 전용) 표시
  - 플랜명, 플랜 코드, 설명(`COMM_CODE`) 및 기간·총 장 수(구약/신약 분량, `plans` 1,000건 분할 조회) 표시

## ver.4.8.261215.1038
- style: 홈 화면(`home.html`) 하단의 관련 링크 카드 삭제

## ver.4.8.261215.1015
- feat: 1년 2독(다회독) 플랜 지원을 위한 기록 이관 및 대용량 조회 개선
  - `edit.html`: 그룹 변경 시 `planMap`을 `sort_order` 오름차순 배열로 구성하고 완료 기록을 순차 매핑하여 `1독 → 2독`, `2독 → 2독`, `2독 → 1독` 이관 모두 안전하게 처리
  - `record.html`: `plans`·`records` 조회에 `fetchAllRows()`(1,000건 분할 조회)를 적용하여 `.limit(1500)` 제한 제거 및 완독 축하 모달의 구약·신약 장 수 동적 표기
  - `bible.html`: 완독 판정 시 `plans`·`records` 조회에 `fetchAllRows()` 적용 및 완독 축하 모달의 구약·신약 장 수 동적 표기

## ver.4.7.261214.1812
- style: 그룹·개인 화면 헤더 문구 정리
  - `index.html`: 그룹 서브타이틀에서 `group` 접미사 제거(그룹명만 표시) 및 `그룹편집` → `그룹 설정` 변경
  - `group-edit.html`: 타이틀 및 헤더 `그룹 편집` → `그룹 설정` 변경
  - `record.html`: 헤더 `설정` 버튼 → `개인 설정` 변경

## ver.4.7.261214.1801
- feat: 관리자 설정 전용 화면(`admin.html`) 추가
  - `season.html`: 헤더 3단 정렬로 `시즌을 선택하세요`와 같은 줄 우측에 `⚙ 관리자 설정` 버튼 추가 및 `sessionStorage` 기반 관리자 인증 상태 공유
  - `admin.html`: 다이얼로그가 아닌 독립 화면(탭 구성)으로 구현
    - 시즌 관리: 시즌(`COMM_CODE`, `code_group = 'ministry'`) 추가, 인라인 수정, 활성 그룹 여부 검증 후 삭제
    - 플랜 관리:
      - UTF-8 BOM CSV 템플릿(`plan_template.csv`) 다운로드, 신규 플랜 CSV 업로드·`book.name_ko` 검증·엑셀/스프레드시트 날짜 형식(`YYYY/M/D`, `MM,DD,YYYY` 등) `YYYY-MM-DD` 자동 정규화·미리보기·300건 배치 등록(실패 시 롤백)
      - CSV 미리보기·등록/동기화 완료 배너·플랜 카드 배지에 구약/신약 장 수(`book.testament` 기준) 표시
      - 플랜 기본정보(플랜명·설명) 인라인 수정
      - 기존 플랜 CSV 다운로드(`plan_<코드>.csv`) 및 CSV 스마트 재업로드(`(book, chapter_no)` 기준 Diff 동기화, 기존 `plans.id` 유지로 `records` 보존, 기록 있는 장 삭제 차단)
      - 플랜 일정 조회(성경 책·날짜 필터, 페이지네이션) 및 개별 행 인라인 추가/수정/삭제
      - 활성 그룹 및 읽기 기록(`records`) 참조 여부 검증 후 플랜 삭제
  - `supabase_migration_admin_grants.sql`: `COMM_CODE`·`plans` 테이블 및 `plans_id_seq` 시퀀스에 대한 `anon` 쓰기 권한 및 RLS 정책 정비

## ver.4.6.261214.1142
- fix: `get_stats_v3` 완독률(`rate`) 정밀도를 소수 셋째 자리로 확대하고 화면 표시는 소수 첫째 자리 반올림 유지
  - `supabase_migration_get_stats_v3_rate_precision.sql`: `get_stats_v3`의 `rate` 계산을 `ROUND(..., 1)`에서 `ROUND(..., 3)`으로 변경하여 반올림 동률로 인한 순위 역전 방지
  - `index.html`: TOP 차트 및 개인별 진도 목록에서 `formatRate()`로 소수 첫째 자리 반올림 값 표시

## ver.4.6.261210.1553
- feat: 그룹 및 사용자 삭제를 소프트 삭제(`use_yn = 'N'`)로 전환하고 사용자 삭제 시 닉네임 확인 모달 추가
  - `supabase_migration_soft_delete_use_yn.sql`: `groups.use_yn`, `users.use_yn` 컬럼 추가, 활성 사용자(`use_yn = 'Y'`) 기준 부분 유니크 인덱스(`users_nickname_group_active_unique`) 적용, `get_stats_v3` 활성 필터 반영
  - `edit.html`: 계정 삭제 시 닉네임 입력 확인 모달(`#deleteUserModal`)을 거쳐 `records`를 보존한 채 `users.use_yn = 'N'`으로 비활성화
  - `group-edit.html`: 활성 사용자(`use_yn = 'Y'`)가 없을 때 암호 확인 후 `groups.use_yn = 'N'`으로 비활성화
  - 전 페이지(`home.html`, `index.html`, `record.html`, `bible.html`, `edit.html`, `group-edit.html`)의 `groups`·`users` 조회에 `use_yn = 'Y'` 조건 반영 및 그룹 생성 시 `insert().select('group_code').single()` 사용
- feat: 시즌 선택 화면(`season.html`) 진입 시 관리자 암호 확인 추가
  - 기존 그룹 생성/삭제와 동일한 암호 입력(힌트: `196FA`)을 통과해야 시즌 목록을 조회·표시하도록 변경

## ver.4.5.261209.1723
- feat: 홈 화면 오늘의 성경 말씀을 YouVersion Verse Image로 교체
  - `home.html`에서 `bible_verses_180.json` 텍스트 카드 대신 YouVersion Verse of the Day 한국어(`ko`) 말씀 이미지(`size=card`)를 표시
  - KST 기준 연중 일수로 조회하고 `localStorage`에 당일 결과를 캐싱하며, 조회 실패 시 카드를 숨김 처리
  - 불필요해진 `Song Myung` 웹폰트 링크 제거

## ver.4.4.261202.1400
- fix: 플랜이 다른 그룹으로 이동 시 기록 이관 정확도 개선
  - `edit.html`에서 완료 기록 이관 시 이관일시 대신 원래 기록의 `updated_at`을 그대로 유지하도록 수정
  - `records`·`plans` 조회에 `.range()` 페이지네이션을 적용해 Supabase 기본 1,000건 제한 초과 시 기록 누락 방지
  - 새 `records` 삽입을 500건 단위로 분할하고, 기록 이전/삭제 오류 시 그룹 이동을 중단하도록 예외 처리 보완

## ver.4.4.261130.0930
- feat: 시즌 선택 화면(`season.html`) 추가 및 `ministry` 기본값 `'0'` 제거
  - `season.html`에서 `COMM_CODE`(`code_group = 'ministry'`) 목록을 `code_cd` 오름차순으로 조회해 시즌명(`code_nm`) 및 설명(`description`) 표시
  - `home.html` 헤더 좌측에 `📅 시즌` 이동 버튼 추가
  - 전 페이지(`home.html`, `index.html`, `record.html`, `edit.html`, `group-edit.html`, `bible.html`)에서 `ministry` 미지정 시 하드코딩된 `'0'` 기본값 제거
  - `group` 링크에 `ministry`가 누락된 경우 `groups` 테이블에서 `ministry_cd`를 자동 조회해 보정하며, 그룹이 없거나 유효한 시즌 정보가 없으면 `season.html`로 이동
- chore: 버전 표기 체계를 `ver.major.minor.yymmdd.HH24mi`로 변경

## ver.4.3.2026.1119
- feat: 그룹 삭제 시 암호 확인 모달 추가
  - `group-edit.html`에서 그룹 삭제 시 신규 그룹 생성과 동일한 암호 입력 확인(힌트: `196FA`) 적용
  - 암호가 일치할 때만 삭제 버튼 활성화

## ver.4.2.2026.1113
- improve: 성경 읽기 진행 정보와 본문 가독성 개선
  - 인덱스·기록 화면의 읽은 장수와 목표 장수에 천 단위 구분 표시
  - 바이블 화면에서 절 번호와 본문 사이의 가로 간격 축소
- fix: 완독 축하 판정 정확도 및 오류 처리 개선
  - 완료한 장의 구약·신약 구분에 맞는 완독만 검사하여 잘못된 구약 폭죽 방지
  - 구약 완독 후 신약 마지막 장 완료 시 전체 66권 완독을 우선 표시
  - 책 구분 조회나 폭죽 실행 오류 시 폭죽을 중단하고 사용자 오류 문구는 표시하지 않음

## ver.4.1.2026.1028
- fix: 진도 화면에서 조회되지 않은 사용자를 자동 등록하지 않고 그룹 메인으로 이동

## ver.4.1.2026.1027
- feat: 개인 설정에서 글자 크기를 조절하고 기록/성경 읽기 화면에 적용
  - 사용자별 글자 크기(100–240%, 기본 120%)를 브라우저 로컬 저장소에 저장

## ver.4.0.2026.1027
- feat: 전체 / 구약 / 신약 3단계 통독 탭 시스템 도입 및 완독 축하 폭죽 효과 추가
  - 완독 축하 기능: 구약 완독(929장), 신약 완독(260장), 전체 완독(1,189장) 달성 시 화면 가득 폭죽(컨페티) 효과와 함께 축하 모달 팝업 표출
  - 메인 화면(`index.html`): 완독률 TOP 차트 및 개인별 진도를 '전체', '구약', '신약' 탭으로 분리
  - 탭 디자인: 폴더형 탭 구조(하단 경계선 제거, 굵은 좌우 세로 구분선) 적용, 탭 상하 폭 축소(컴팩트화), 탭·차트 색상 일체화
    - 전체: 네이비 블루 계열
    - 구약: 앰버/브라운 계열
    - 신약: 에메랄드 그린 계열
  - 레이아웃 개선: '나의 성경 읽기' 카드를 메인 화면 최하단으로 재배치
  - 로컬 브라우저 기억: 마지막으로 선택한 탭(`readbible_tab`)을 기억하여 재방문 시 자동 유지
  - 텍스트 변경: '전체 참여 현황'을 '개인별 진도'로 명확화
  - 진도 화면(`record.html`): 선택된 탭(전체/구약/신약)에 맞추어 성경 일정 및 완료율 자동 필터링
  - 홈 화면(`home.html`): 오늘의 말씀 하단에 '관련 링크' 섹션 추가 (열왕기 재위기간, 역대상 족보)
  - Supabase 마이그레이션: 구약/신약 분리 통계 집계를 위한 `get_stats_v3(p_group_code, p_testament)` 함수 추가

## ver.3.21.2026.1026
- refactor: 사용자 소속 조회에서 `users.ministry_cd` 의존성 제거
  - 사용자 조회·등록·수정 기준을 `nickname`과 전역 고유 `group_code`로 단순화
  - `get_stats_v2(p_group_code)` 함수로 그룹 통계 조회 전환
  - `groups.group_code` UNIQUE 및 `users.group_code` 외래키 마이그레이션 추가

## ver.3.20.2026.1012
- fix: 나훔서 성경 본문 조회 오류 수정
  - 나훔서 표준 책 식별자를 `NAH`에서 `NAM`으로 변경

## ver.3.20.2026.0727
- feat: 홈 화면 오늘의 성경 말씀 카드 추가
  - `bible_verses_180.json`에서 날짜별 암송구절을 선택해 그룹 목록 하단에 표시
  - 카드 배경을 헤더 색상과 맞추고 장식 서체로 말씀 본문을 표시

## ver.3.19.2026.0706
- feat: YouVersion 성경 본문 출처 표시 추가
  - KLB/NIV11 본문 하단 우측에 저작권 및 제공 출처 문구 표시
  - KJV는 기존처럼 별도 YouVersion 출처 문구 미표시

## ver.3.18.2026.0706
- feat: NIV(2011) 성경 버전 지원 추가
  - 화면 표시명: `NIV(2011)`, 저장 코드: `NIV11`
  - YouVersion Bible ID 111로 본문 조회
  - bible.html 상단 성경 버전 콤보와 edit.html 프로필 편집에 NIV(2011) 옵션 추가
- fix: YouVersion HTML 파서 확장
  - NIV11처럼 한 문단 안에 여러 절 번호가 있는 응답을 절 단위로 분리
  - KLB 대표 장 비교 확인: 기존 KLB 파싱 결과 유지

## ver.3.17.2026.0706
- feat: bible.html 상단 헤더에 성경 버전 선택 콤보 추가
  - 개역한글(KJV) / 현대인의성경(KLB) 선택 가능
  - 사용자별 기본 성경 버전(`users.bible_ver_cd`)을 콤보 기본값으로 반영
  - 콤보 변경 시 개인 설정 저장 후 현재 장 본문을 선택한 버전으로 다시 조회
- feat: 로컬 개발용 Node.js 서버에 YouVersion 프록시 통합
  - `/youversion/*` 경로로 KLB 본문 요청 프록시
  - `YOUVERSION_API_KEY` 환경변수 및 `.env` 로딩 지원

## ver.3.16.2026.0527
- fix: KLB(현대인의 성경) 테이블 형식 절 누락 문제 수정
  - tr마다 절 번호 있는 테이블 (민수기 1장 방식): 각 행을 절로 처리
  - 절 번호 없는 테이블 (민수기 4장 방식): 이전 절에 테이블 HTML 그대로 표시

## ver.3.13.2026.0507
- fix: KLB 합쳐진 절 번호 표시 오류 수정 (예: 2-3이 2로만 표시되던 문제)

## ver.3.12.2026.0507
- refactor: YouVersion HTML 파싱 로직 단순화
  - 깊이 우선 순회 제거, div 순차 순회로 교체 (100줄 → 15줄)
  - 시편 등 시 형식 구절 개행 정상 처리

## ver.3.11.2026.0502
- fix: YouVersion API (현대인의 성경) 절 파싱 로직 완전 개선
  - 누락된 절 복구 (민수기 23:16-19, 22, 24 등)
  - TEXT_NODE 기반 파싱으로 div 경계 무시
  - 절 번호 자동 제외
  - 요소 경계에 띄어쓰기 자동 추가
  - 절 내부 개행 유지 및 `<br>` 렌더링

## ver.3.10.2026.0429
- feat: 헤더 제목을 ministry code_nm으로 표시
  - 기본값: "✝ 2026 성경통독"
  - ministry가 있을 경우: "✝ {ministry.code_nm}" (예: "✝ 연세대학교회")
  - home.html, index.html 제목 개선
- feat: home.html 신규그룹 등록에 암호 입력 필드 추가
  - 캡션: "암호", 힌트: "196FA", 정답: 7183
  - 암호 일치 시에만 저장 버튼 활성화
- feat: index.html 차트 TOP 수 선택값 localStorage 저장
  - 3, 5, 10 중 선택한 값을 로컬에 저장
  - 다음 방문 시 이전 설정값으로 자동 복원
  - 그룹별로 독립적으로 저장

## ver.3.9.2026.0424
- feat: 그룹/미니스트리 존재 여부 검증
  - 존재하지 않는 그룹 접근 방지 (orphaned URL 차단)
  - record.html, bible.html, edit.html, group-edit.html에 validateGroup() 추가
  - 존재하지 않는 그룹으로의 직접 URL 접근 시 안전한 페이지로 리디렉션

## ver.3.8.2026.0423
- feat: 그룹 코드/명 분리 (group_code: 불변 ID, group_nm: 명칭)
  - group_code: 'G0001' 형식으로 자동 채번
  - group_nm: 그룹명으로 사용자 변경 가능
  - 그룹명 변경 시 URL 안정성 보장
- fix: 프로필 편집에서 그룹 드롭다운에 group_nm 표시

## ver.3.7.2026.0422
- feat: 헤더에 ministry별 제목 표시
  - COMM_CODE 테이블에서 ministry code_nm 조회
  - 각 ministry마다 다른 제목 표시 (예: "연세대학교회", "제1청장년" 등)
- fix: 프로필 편집, 성경 읽기에서 ministry 필터링 추가
  - edit.html: 그룹 선택 시 ministry 필터링
  - bible.html: 그룹/사용자 조회 시 ministry 필터링

## ver.3.6.2026.0422
- feat: ministry 계층 완전 적용
  - get_stats() 함수: ministry_cd 파라미터 추가
  - 그룹별 독립적인 통계 계산
  - plan_set_id 컬럼 제거 예정 (plan_set_cd로 완전 전환)
- refactor: Supabase 마이그레이션 정리
  - supabase_migration_drop_plan_set_id.sql 추가

## ver.3.4.2026.0419
- fix: 문자 인코딩 문제 예방 (한글 깨짐 현상 방지)
  - 모든 입력 폼에 accept-charset="UTF-8" 추가
  - 입력값 정규화 함수 추가 (한글, 영문, 숫자, 공백, 기호만 허용)

## ver.3.4.2026.0414
- feat: plan_set_id=3 읽기 일정 추가 (2026-02-09 ~ 2026-11-26, 1,189장)
- feat: RNKSV(새번역) 성경 버전 지원 추가
  - Supabase verse 테이블에서 로드
  - 마이그레이션: supabase_migration_version_id.sql (SAENEW → RNKSV)
- refactor: 성경 버전 분기 로직 개선
  - KLB: YouVersion API (현대인의 성경)
  - KJV: helloao.org API (개역한글)
  - 그 외: Supabase verse 테이블

## ver.3.3.2026.0413
- chore: 성경 버전 기본값을 개역한글(KJV)로 변경
- chore: groups 테이블 version_id 사용 제거 (groups.version_id 컬럼 삭제 가능)
- fix: 그룹 편집 화면에서 성경 버전 편집 기능 제거

## ver.3.2.2026.0413
- feat: 사용자별 성경 버전 설정 기능 추가
  - edit.html: 프로필 편집 페이지에 성경 버전 선택 필드 추가 (KLB/KJV)
  - users.bible_ver_cd 컬럼 참조 (groups.version_id 대신)
  - KLB: YouVersion API (현대인의 성경)
  - KJV: helloao.org API (개역한글)
  - 신규 사용자 기본값: KLB

## ver.3.1.2026.0413
- feat: YouVersion Platform API를 통한 KLB(Korean Living Bible) 지원 추가
  - bible.html: version_id = 'KLB' 설정 시 YouVersion API에서 KLB 본문 로드
  - youversion-proxy: Supabase Edge Functions로 CORS 프록시 구현
  - 로컬 개발: 로컬 Node.js 프록시 서버 지원
  - 절 단위 파싱: HTML format 활용으로 1회 API 요청만 사용 (빠른 로드)

## ver.2.9.2026.0408
- bible.html: 헤더 플랜 날짜를 맨 우측 끝으로 이동

## ver.2.8.2026.0408
- bible.html: 헤더 우측에 플랜 날짜(월/일(요일)) 표시 추가

## ver.2.7.2026.0406
- group-edit.html: 그룹 삭제 버튼 추가 (사용자 있을 시 삭제 차단)

## ver.2.6.2026.0406
- edit.html: 그룹 변경 입력을 콤보박스 선택으로 변경
- get_stats RPC: 날짜 기준 UTC → KST(Asia/Seoul) 자정 기준으로 변경
- get_stats RPC: 동률 정렬 기준 → 최초 완료 시점(MAX updated_at WHERE completed) ASC

## ver.2.5.2026.0406
- index.html: TOP 콤보박스 폰트를 완독률 헤더와 동일하게 조정

## ver.2.4.2026.0406
- index.html: 완독률 차트 TOP 인원 선택 콤보박스 추가 (3/5/10명, 기본 5명)

## ver.2.3.2026.0406
- home.html: 타이틀에 연세대학교회 추가

## ver.2.2.2026.0406
- 버전 체계 변경: yyyy.mmdd.일련번호 → major.minor.yyyy.mmdd
- home.html: 버전 정보 우측 하단 표시 추가

## ver.2.1.2026.0406 (구 ver.2026.0426.1)
- home.html: 신규 그룹 생성 버튼을 헤더 우측으로 이동
- index.html: 그룹/플랜 표시 형식 변경 (`그룹명 group`)
- index.html: 그룹편집·공유 버튼 헤더 우측 정렬
- index.html: 공유 버튼 클릭 시 URL 복사 + "복사됨!" 2초 표시
- group-edit.html: 저장 후 링크 자동 복사 + 확인 팝업 표시
- index.html: 존재하지 않는 그룹 접근 시 home.html 리디렉션

## ver.2.0.2026.0406
- home.html: 그룹 목록 화면 신규 추가 (그룹 버튼 목록 + 신규 생성 모달)
- group-edit.html: 그룹 편집 화면 신규 추가 (그룹명 변경)
- edit.html: 프로필 편집 화면 추가 (닉네임/그룹 변경, 기록 이전, 계정 삭제)
- record.html: 헤더에 편집 버튼 추가
- index.html: 신규 사용자 등록 확인 절차 추가

---

## 이전 버전 (버전 관리 이전)

- bible.html: 성경 본문 소스 분기 (version_id 기반 DB/API 선택)
- bible.html: 전각 역슬래시(＼) 개행 처리, verse 주석 영문자 제거
- index.html: 그룹/플랜 텍스트 영어로 변경, 글자 크기 확대
- index.html: 그룹별 플랜(plan_set_id) 분리 지원
- index.html: 완독률 TOP 10 차트 추가
- bible.html: 스크롤 끝까지 내리면 읽기 완료 자동 처리
- bible.html: 이전/다음 장 이동 버튼 추가
- 초기 출시: 리더보드, 닉네임 로그인, 개인 진도 화면, 성경 읽기 화면
