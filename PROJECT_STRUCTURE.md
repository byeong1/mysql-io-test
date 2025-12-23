# 프로젝트 구조

## 디렉토리 레이아웃

```
mysql-IO-test/
├── src/                                    # NestJS 소스 코드
│   ├── main.ts                            # 애플리케이션 진입점
│   ├── app.module.ts                      # 루트 모듈
│   ├── app.controller.ts                  # 루트 컨트롤러 (헬스 체크)
│   ├── app.service.ts                     # 루트 서비스
│   ├── io-measurement/                    # I/O 측정 모듈
│   │   ├── io-measurement.module.ts       # 모듈 정의
│   │   ├── io-measurement.controller.ts   # API 엔드포인트
│   │   └── io-measurement.service.ts      # 핵심 측정 로직
│   └── prisma/                            # Prisma ORM 서비스
│       └── prisma.service.ts              # Prisma 클라이언트 래퍼
│
├── prisma/                                # Prisma 설정
│   ├── schema.prisma                      # 데이터베이스 스키마
│   └── seed.ts                            # 데이터 초기화 스크립트
│
├── sql/                                   # SQL 스크립트
│   ├── setup.sql                          # 테이블 생성 및 초기 데이터
│   └── measure_io.sql                     # 직접 I/O 측정 쿼리 (참고용)
│
├── dist/                                  # 컴파일된 JavaScript (생성됨)
├── node_modules/                          # npm 패키지 (생성됨)
│
├── package.json                           # NPM 설정
├── tsconfig.json                          # TypeScript 설정
├── .env                                   # 환경 변수
├── .gitignore                             # Git 무시 파일
│
├── README.md                              # 상세 문서
├── QUICKSTART.md                          # 빠른 시작 가이드
├── PROJECT_STRUCTURE.md                   # 이 파일
├── init-project.sh                        # 초기 설정 스크립트
│
└── WORK_LOG.md                            # 작업 로그 (생성됨)
```

## 주요 파일 설명

### 설정 파일

| 파일 | 설명 |
|------|------|
| `package.json` | NPM 패키지 설정 및 스크립트 |
| `tsconfig.json` | TypeScript 컴파일러 설정 |
| `.env` | 환경 변수 (DB 연결 정보, 포트 등) |
| `.gitignore` | Git 제외 패턴 |

### 소스 코드 (src/)

#### main.ts
```typescript
// 애플리케이션 부트스트랩
// NestFactory로 앱 생성 및 포트 리스닝
```

#### app.module.ts
```typescript
// ConfigModule 및 IOMeasurementModule import
// 전체 애플리케이션 모듈 구성
```

#### io-measurement/
3가지 쿼리 방식의 I/O 측정을 담당하는 모듈:

1. **io-measurement.service.ts**
   - `measureJoinMethod()`: JOIN 방식 측정
   - `measureExistsMethod()`: EXISTS 방식 측정
   - `measureCacheColumnMethod()`: 캐시 컬럼 방식 측정
   - `runComparison()`: 3가지 방식 비교 및 분석
   - `getHandlerStats()`: MySQL Handler 통계 조회

2. **io-measurement.controller.ts**
   - `GET /io-measurement/join`: JOIN 방식 측정 API
   - `GET /io-measurement/exists`: EXISTS 방식 측정 API
   - `GET /io-measurement/cache`: 캐시 컬럼 방식 측정 API
   - `GET /io-measurement/compare`: 전체 비교 API (권장)

3. **io-measurement.module.ts**
   - 서비스와 컨트롤러 통합

### Prisma 설정 (prisma/)

#### schema.prisma
```prisma
// 3개 모델 정의
model CourseLectures { ... }     // 강의 정보 + 캐시 컬럼
model Assets { ... }              // 자산 정보 (VIDEO/DOCUMENT)
model MapCourseLectureAsset { ... } // N:M 매핑 테이블
```

#### seed.ts
```typescript
// 테스트 데이터 자동 생성
// course_lectures: 10건
// assets: 60건 (VIDEO 10 + DOCUMENT 50)
// mappings: 60건 (강의당 6개)
```

### SQL 스크립트 (sql/)

#### setup.sql
```sql
-- CREATE TABLE course_lectures
-- CREATE TABLE assets
-- CREATE TABLE map_course_lecture_asset
-- INSERT INTO assets (60개 행)
-- INSERT INTO course_lectures (10개 행)
-- INSERT INTO map_course_lecture_asset (60개 매핑)
```

#### measure_io.sql (참고용)
직접 MySQL에서 I/O 측정하는 쿼리들

### 문서 파일

| 파일 | 설명 |
|------|------|
| `README.md` | 프로젝트 전체 문서 |
| `QUICKSTART.md` | 5분 안에 시작하기 |
| `PROJECT_STRUCTURE.md` | 이 파일 |

### 초기화 스크립트

#### init-project.sh
```bash
# 자동 초기 설정 스크립트
# 1. npm install
# 2. prisma generate
# 3. MySQL 서비스 확인
# 4. 데이터베이스 설정
# 5. .env 파일 생성
# 6. 데이터 검증
# 7. npm build
```

## 데이터 흐름

### API 요청 흐름

```
클라이언트 요청
    ↓
AppController (라우팅)
    ↓
IOMeasurementController (API 엔드포인트)
    ↓
IOMeasurementService
    ├─ measureJoinMethod()
    ├─ measureExistsMethod()
    ├─ measureCacheColumnMethod()
    └─ runComparison()
    ↓
MySQL (Handler 통계 조회)
    ↓
응답 데이터 반환
    ↓
클라이언트
```

### I/O 측정 흐름

```
1. FLUSH STATUS (Handler 통계 초기화)
    ↓
2. 반복 루프 (iterations 횟수만큼)
    ├─ 쿼리 실행 (JOIN / EXISTS / CACHE)
    └─ 다음 반복
    ↓
3. SHOW SESSION STATUS (Handler 통계 수집)
    ↓
4. 통계 분석 및 계산
    ├─ 총 I/O = read_key + read_next + read_rnd_next
    ├─ I/O per query = 총 I/O / iterations
    ├─ AWS 비용 = (I/O * 1000 / 1M) * $0.2 * 30일
    └─ 성능 개선율
    ↓
5. 응답 반환
```

## 모듈 간 의존성

```
AppModule
├── ConfigModule (환경 설정)
└── IOMeasurementModule
    ├── IOMeasurementController
    │   └── IOMeasurementService
    │       └── PrismaService
    │           └── Prisma Client
    └── PrismaService
        └── Prisma Client
```

## 데이터베이스 스키마

### course_lectures 테이블

```sql
CREATE TABLE course_lectures (
  id INT PRIMARY KEY AUTO_INCREMENT,
  course_id INT NOT NULL,
  sequence INT NOT NULL,
  title VARCHAR(100),
  is_video_asset TINYINT DEFAULT 0,      -- ← 캐시 컬럼 (Method 3)
  is_document_asset TINYINT DEFAULT 0,   -- ← 캐시 컬럼 (Method 3)
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP NULL
);
```

### assets 테이블

```sql
CREATE TABLE assets (
  id INT PRIMARY KEY AUTO_INCREMENT,
  url LONGTEXT NOT NULL,
  type TINYINT DEFAULT 1,               -- 1=VIDEO, 2=DOCUMENT
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP NULL,
  INDEX idx_type (type)
);
```

### map_course_lecture_asset 테이블

```sql
CREATE TABLE map_course_lecture_asset (
  id INT PRIMARY KEY AUTO_INCREMENT,
  course_lecture_id INT NOT NULL,
  asset_id INT NOT NULL,                -- ← Method 1&2에서 JOIN 필요
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP NULL,
  UNIQUE KEY uk_course_lecture_asset (course_lecture_id, asset_id),
  INDEX idx_course_lecture_id (course_lecture_id),
  INDEX idx_asset_id (asset_id)
);
```

## NPM 스크립트

| 스크립트 | 명령어 | 설명 |
|---------|--------|------|
| start | `nest start` | 프로덕션 실행 |
| start:dev | `nest start --watch` | 개발 모드 (자동 재시작) |
| start:debug | `nest start --debug --watch` | 디버그 모드 |
| build | `nest build` | 프로덕션 빌드 |
| test | `jest` | 유닛 테스트 |
| test:e2e | `jest --config ./test/jest-e2e.json` | E2E 테스트 |
| prisma:generate | `prisma generate` | Prisma Client 생성 |
| prisma:migrate | `prisma migrate dev` | 마이그레이션 |
| prisma:studio | `prisma studio` | Prisma Studio (GUI) |
| seed | `ts-node prisma/seed.ts` | 데이터 초기화 |

## 환경 변수

### .env 파일

```env
# 데이터베이스 연결
DATABASE_URL="mysql://root@localhost:3306/practice_database"

# 애플리케이션
NODE_ENV=development
PORT=3000

# 추가 DB 설정 (mysql2 드라이버용)
DB_HOST=localhost
DB_USER=root
DB_PASSWORD=
DB_NAME=practice_database
```

## 테스트 데이터

### 생성되는 데이터

- **course_lectures**: 10건
  - ID: 1-10
  - courseId: 1 (모두 동일 강의 내 10개 회차)
  - sequence: 1-10
  - isVideoAsset: true (모두)
  - isDocumentAsset: true (모두)

- **assets**: 60건
  - VIDEO (type=1): 10개 (ID 1-10)
  - DOCUMENT (type=2): 50개 (ID 11-60)

- **mappings**: 60건
  - 각 강의(lecture)당 6개 매핑
  - Lecture 1: Asset 1 (video) + 11-15 (docs) = 6개
  - Lecture 2: Asset 2 (video) + 16-20 (docs) = 6개
  - ...
  - Lecture 10: Asset 10 (video) + 56-60 (docs) = 6개

## 측정 메커니즘

### Handler 통계

MySQL의 Handler 통계는 쿼리가 데이터에 접근하는 방식을 측정:

- **Handler_read_key**: 인덱스로 접근한 행 수
- **Handler_read_next**: 인덱스 범위 스캔 후 다음 행 읽기
- **Handler_read_rnd_next**: Full Table Scan의 다음 행 읽기

### 측정 로직

```typescript
1. FLUSH STATUS // 초기화
2. FOR i = 1 to iterations:
     - 쿼리 실행
3. SHOW SESSION STATUS LIKE 'Handler%' // 통계 수집
4. 계산:
   totalIO = read_key + read_next + read_rnd_next
   ioPerQuery = totalIO / iterations
5. AWS 비용 = (ioPerQuery * 1000 / 1M) * $0.2 * 30
```

## 성능 비교 예상

| 방식 | I/O/쿼리 | 비용/월 | 상대속도 |
|------|--------|-------|--------|
| JOIN | 20 | $0.12 | 1.0x |
| EXISTS | 17 | $0.102 | 1.1x |
| **CACHE** | **1** | **$0.006** | **12x** |

## 추가 리소스

- [NestJS 공식 문서](https://docs.nestjs.com/)
- [Prisma 공식 문서](https://www.prisma.io/)
- [MySQL Handler 통계](https://dev.mysql.com/doc/refman/8.0/en/server-status-variables.html)
- [AWS RDS 가격](https://aws.amazon.com/rds/pricing/)

---

**마지막 업데이트**: 2025-12-23
