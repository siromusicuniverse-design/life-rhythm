LIFE RHYTHM 5.0 — Cloud & Together Edition
========================================
4.2의 캘린더, 메모, 습관, 목표 및 백업을 기반으로 만든 업데이트입니다.

먼저 기존 앱에서 더보기 → JSON 백업을 실행하고 백업 파일을 안전하게 보관하세요.
새 주소로 변경하는 경우 브라우저의 기존 기기 저장 데이터는 자동으로 이동하지 않습니다.

[기기 저장 버전]
cloud-config.js가 빈 상태이면 로그인 없이 기존처럼 기기 내 저장만 합니다.
index.html, cloud-config.js, manifest.webmanifest, sw.js, icon-192.png, icon-512.png를
같은 디렉터리로 배포하세요. 기존 Netlify 주소에 덮어쓰면 기존 로컬 저장 키가 유지됩니다.
GitHub Pages: 공개 저장소 생성 → 위 6개 파일 업로드 → Settings → Pages →
Deploy from a branch → main / (root) → Save. HTTPS 주소를 Safari에서 열어 홈 화면에 추가하세요.
GitHub Pages는 코드가 공개됩니다. JSON 백업, 인증 비밀키, 개인 자료를 저장소에 올리지 마세요.

[구글 로그인 및 공유 캘린더 설정 — 반드시 필요한 최초 설정]
1. https://supabase.com/dashboard 에서 새 프로젝트를 만듭니다.
2. SQL Editor → New query → schema.sql의 전체 내용을 실행합니다 (새 프로젝트에서 1회만).
   SQL은 별도로 제공된 설정 파일입니다. 공개 웹사이트에 올릴 필요가 없습니다.
3. 프로젝트 Connect 또는 Settings → API Keys에서 Project URL과 publishable key를 확인합니다.
   cloud-config.js의 url, key에 각각 입력하세요. 기존 anon JWT도 지원합니다.
   절대로 service_role, sb_secret_, Google Client Secret을 앱 코드나 GitHub에 넣지 마세요.
4. https://console.cloud.google.com/ 에서 프로젝트를 만들고 Google Auth Platform의 Branding,
   Audience, Data Access 설정을 진행합니다. 기본 openid/email/profile만 사용합니다.
   External/Testing이면 본인과 공유할 상대 구글 이메일을 테스트 사용자로 추가합니다.
5. Google Auth Platform → Clients → Create Client → Web application.
   Authorized redirect URIs에 Supabase Google provider 화면의 Callback URL을 정확히 등록합니다
   (일반적으로 https://PROJECT_REF.supabase.co/auth/v1/callback).
   Client ID/Secret을 Supabase Authentication → Sign In / Providers → Google에만 입력하고 활성화합니다.
6. Supabase Authentication → URL Configuration: Site URL에는 실제 배포 주소를,
   Redirect URLs에는 실제 앱 경로(예: https://USERNAME.github.io/REPO/ 및 .../index.html)를 등록합니다.
   실제 경로에 맞게 정확히 등록하세요. 공개 웹사이트 배포는 위 6개 파일만 사용합니다.
7. 앱을 HTTPS로 열고 Google 계정으로 로그인합니다. 처음 빈 개인 클라우드 캘린더에서는
   같은 주소에 남아 있는 기존 기기 데이터를 복사할지 묻습니다. 다른 주소라면 개인 공간에서
   기존 JSON 백업을 복원하세요. 공유 공간에는 개인 백업을 복원하지 마세요.
8. 저장 상태가 '클라우드 저장 완료'인지 확인한 다음 다른 브라우저에서 같은 계정으로 로그인해
   일정/목표가 보이는지 확인합니다. 초대 테스트는 반드시 별도 계정으로 확인하세요.

[공유 캘린더]
상단 워크스페이스 버튼 → 공유 캘린더 만들기 → 만든 공간 선택 → 초대 및 멤버 관리 → 이메일 등록.
상대에게 앱 주소를 직접 보내세요. 자동 초대 메일 발송은 구현하지 않았습니다.
상대가 초대받은 구글 이메일로 로그인 → 워크스페이스 → 받은 초대 수락.
모든 멤버는 해당 공유 공간의 일정, 반복 일정, 목표, 할 일, 습관, 메모 등을 보고 편집할 수 있습니다.
개인 공간은 각 계정별로 따로 유지됩니다. 읽기 전용 역할은 아직 없습니다.
공유 공간의 소유자는 멤버 권한 및 초대를 취소할 수 있습니다. 이미 상대 기기에 저장/백업된
데이터까지 원격으로 삭제하는 기능은 없습니다.

[동기화]
각 공간의 전체 데이터 스냅샷을 서버에 저장하고 버전 번호로 동시 수정 충돌을 감지합니다.
앱이 열려 있을 때 약 12초 간격으로 다른 기기 변경을 확인합니다. 실시간 공동 편집은 아닙니다.
충돌 시 자동 덮어쓰기하지 않습니다. 워크스페이스 메뉴에서 현재 변경을 JSON 백업한 후 서버 버전을
불러오고 필요한 변경을 수동 재입력하세요. 전체 JSON 복원은 병합이 아니므로 주의하세요.
오프라인 저장은 기기 저장 공간과 유효 세션에 의존합니다. 로그인 라이브러리는 인터넷이 필요할 수
있습니다. 기기 캐시가 삭제되거나 로그인이 만료되면 온라인 재연결이 필요합니다.
기기 로컬 캐시는 암호화된 별도 금고가 아니므로 신뢰하는 개인 기기에서 사용하세요.
사진/첨부는 기존 방식(메모 첨부 개당 800KB)대로 스냅샷에 포함됩니다. 대량 파일 저장용 아님.
자동 클라우드 저장은 백업을 대체하지 않습니다. 정기적으로 별도 JSON 백업을 보관하세요.

[테스트 및 제한]
JS 구문 검사, Chromium 모바일 에뮬레이션/모의 저장 및 모의 RPC로 일간 목표 생성,
개인/공유 데이터 분리, 공유 반복 일정, 동기화 충돌 보존을 확인했습니다.
실제 Supabase SQL 실행, Google OAuth, 여러 계정 간 접근권한, iPhone Safari/PWA 테스트는
계정 설정 후 별도 검증이 필요합니다. 결제/사용량 한도는 공급자 요금제를 확인하세요.
Apple 네이티브 위젯, 푸시 알림, Apple Calendar 양방향 연동, 자동 이메일은 이번 버전에 없습니다.

공식 참고:
https://supabase.com/docs/guides/auth/social-sign-in/auth-google
https://supabase.com/docs/guides/auth/redirect-urls
https://supabase.com/docs/guides/database/postgres/row-level-security
