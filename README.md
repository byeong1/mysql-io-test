# MySQL I/O 성능 측정 - JOIN vs EXISTS vs 캐시 컬럼

NestJS + Prisma 기반의 MySQL I/O 성능 측정 도구입니다.

## 프로젝트 개요

JOIN 방식, EXISTS 방식, 캐시 컬럼 방식의 세 가지 쿼리 패턴을 비교하여 I/O 작업 횟수와 비용을 측정합니다.

### 측정 대상 쿼리

1. **Method 1: JOIN 방식** (Prisma findFirst)
   ```typescript
   const hasVideo = await prisma.mapCourseLectureAsset.findFirst({
     where: {
       courseLectureId: lectureId,
       asset: { type: 1 }
     }
   });
   ```
   - Handler_read_key: 인덱스 읽기 요청
   - Handler_read_next: 인덱스 순차 읽기

2. **Method 2: EXISTS 방식** (Raw Query)
   ```sql
   SELECT EXISTS (
     SELECT 1 FROM map_course_lecture_asset mcla
     JOIN assets a ON mcla.asset_id = a.id
     WHERE mcla.course_lecture_id = ? AND a.type = 1
   ) as hasVideo;
   ```

3. **Method 3: 캐시 컬럼 방식**
   ```sql
   SELECT is_video_asset, is_document_asset
   FROM course_lectures
   WHERE id = ?;
   ```

## 설치 및 설정

### 1. 의존성 설치

```bash
npm install
```

### 2. Prisma 설정

```bash
# Prisma Client 생성
npx prisma generate

# 데이터베이스 마이그레이션 (선택사항)
npx prisma migrate dev
```

### 3. MySQL 데이터베이스 설정

#### Option A: setup.sql 사용

```bash
mysql -u root practice_database < setup.sql
```

#### Option B: Prisma seed 사용

```bash
npm run seed
```

### 4. 환경 변수 설정 (.env)

```env
DATABASE_URL="mysql://root@localhost:3306/practice_database"
NODE_ENV=development
PORT=3000
DB_HOST=localhost
DB_USER=root
DB_PASSWORD=
DB_NAME=practice_database
```

## 실행 방법

### 개발 모드 실행

```bash
npm run start:dev
```

### 프로덕션 빌드

```bash
npm run build
npm run start
```

## API 엔드포인트

### 1. 헬스 체크

```bash
curl http://localhost:3000/health
```

응답:
```json
{
  "status": "ok",
  "message": "MySQL I/O Measurement Server is running",
  "endpoints": {
    "singleMeasurement": {
      "join": "GET /io-measurement/join?lectureId=1&iterations=100",
      "exists": "GET /io-measurement/exists?lectureId=1&iterations=100",
      "cache": "GET /io-measurement/cache?lectureId=1&iterations=100"
    },
    "comparison": "GET /io-measurement/compare?lectureId=1&iterations=100"
  }
}
```

### 2. 단일 방식 측정

#### JOIN 방식

```bash
curl "http://localhost:3000/io-measurement/join?lectureId=1&iterations=100"
```

#### EXISTS 방식

```bash
curl "http://localhost:3000/io-measurement/exists?lectureId=1&iterations=100"
```

#### 캐시 컬럼 방식

```bash
curl "http://localhost:3000/io-measurement/cache?lectureId=1&iterations=100"
```

### 3. 전체 비교 측정 (권장)

```bash
curl "http://localhost:3000/io-measurement/compare?lectureId=1&iterations=100"
```

응답 예시:

```json
{
  "status": "success",
  "data": {
    "methods": [
      {
        "method": "JOIN",
        "iterations": 100,
        "handlerReadKey": 1200,
        "handlerReadNext": 800,
        "handlerReadRndNext": 0,
        "totalIO": 2000,
        "ioPerQuery": "20.00",
        "executionTimeMs": 145
      },
      {
        "method": "EXISTS",
        "iterations": 100,
        "handlerReadKey": 1000,
        "handlerReadNext": 700,
        "handlerReadRndNext": 0,
        "totalIO": 1700,
        "ioPerQuery": "17.00",
        "executionTimeMs": 128
      },
      {
        "method": "CACHE_COLUMN",
        "iterations": 100,
        "handlerReadKey": 100,
        "handlerReadNext": 0,
        "handlerReadRndNext": 0,
        "totalIO": 100,
        "ioPerQuery": "1.00",
        "executionTimeMs": 12
      }
    ],
    "comparison": {
      "joinVsCache": {
        "ioReduction": "95.00",
        "costSavings": "0.0380",
        "speedup": "12.08"
      },
      "existsVsCache": {
        "ioReduction": "94.12",
        "costSavings": "0.0322",
        "speedup": "10.67"
      }
    },
    "recommendations": {
      "best": "CACHE_COLUMN",
      "reason": "Single index seek with minimal I/O operations",
      "joinVsCache": {
        "ioReduction": "95.00% reduction",
        "monthlyCostSavings": "$0.0380",
        "speedup": "12.08x faster"
      },
      "existsVsCache": {
        "ioReduction": "94.12% reduction",
        "monthlyCostSavings": "$0.0322",
        "speedup": "10.67x faster"
      }
    }
  }
}
```

## 파라미터

| 파라미터 | 기본값 | 설명 |
|---------|--------|------|
| lectureId | 1 | 테스트할 강의 ID |
| iterations | 100 | 각 쿼리 방식 반복 횟수 |

## MySQL Handler 통계

측정되는 Handler 통계:

- **Handler_read_key**: 인덱스를 통한 읽기 요청 횟수
- **Handler_read_next**: 인덱스 범위 스캔 후 다음 행 읽기
- **Handler_read_rnd_next**: Full Table Scan의 다음 행 읽기

## AWS RDS 비용 계산

계산식:
- AWS RDS I/O 비용: $0.2 per 1M requests
- 월간 비용 = (I/O per query × 1000 / 1,000,000) × $0.2 × 30일

예시:
- JOIN: 20 I/O per query → $0.12/월 (1000 호출 기준)
- EXISTS: 17 I/O per query → $0.102/월
- CACHE: 1 I/O per query → $0.006/월

**월간 절감액**: JOIN → CACHE = $0.114/월 (95% 감소)

## 테스트 데이터 구조

- **course_lectures**: 10건
- **assets**: 60건 (VIDEO 10개, DOCUMENT 50개)
- **map_course_lecture_asset**: 60건 매핑 (강의당 VIDEO 1개 + DOCUMENT 5개)

## 프로젝트 구조

```
src/
├── main.ts                           # 진입점
├── app.module.ts                     # 루트 모듈
├── app.controller.ts                 # 루트 컨트롤러
├── app.service.ts                    # 루트 서비스
├── io-measurement/
│   ├── io-measurement.module.ts      # I/O 측정 모듈
│   ├── io-measurement.controller.ts  # I/O 측정 컨트롤러
│   └── io-measurement.service.ts     # I/O 측정 서비스
└── prisma/
    └── prisma.service.ts            # Prisma ORM 서비스

prisma/
├── schema.prisma                     # Prisma 스키마
└── seed.ts                          # 데이터베이스 시드 스크립트

sql/
├── setup.sql                        # 테이블 및 데이터 생성
└── measure_io.sql                   # I/O 측정 쿼리
```

## 사용 시나리오

### 시나리오 1: 기본 성능 비교

```bash
# 100회 반복으로 기본 성능 비교
curl "http://localhost:3000/io-measurement/compare?iterations=100"
```

### 시나리오 2: 더 정확한 측정 (높은 반복)

```bash
# 1000회 반복으로 더 정확한 통계
curl "http://localhost:3000/io-measurement/compare?iterations=1000"
```

### 시나리오 3: 특정 강의만 측정

```bash
# 강의 5번만 측정
curl "http://localhost:3000/io-measurement/compare?lectureId=5&iterations=100"
```

## 성능 최적화 권장사항

### 1. 캐시 컬럼 방식 사용

- **장점**: 최소한의 I/O 작업, 빠른 응답 시간
- **단점**: 스키마 변경, 데이터 동기화 필요
- **비용**: 95% I/O 감소 시 월간 $0.11 절감 (1000 호출 기준)

### 2. EXISTS 방식 (대안)

- **장점**: JOIN보다 약 15% I/O 감소
- **단점**: 캐시 컬럼보다 94% 더 많은 I/O
- **용도**: 실시간 데이터가 중요한 경우

### 3. JOIN 방식 (피할 것)

- **문제점**: 가장 많은 I/O 작업 (2000+ operations)
- **비용**: 가장 높은 월간 비용 ($0.12/월)
- **제한**: 관계형 데이터가 필요할 때만 사용

## 문제 해결

### 데이터베이스 연결 오류

```bash
# MySQL 연결 확인
mysql -u root -h localhost practice_database

# .env 파일 확인
cat .env
```

### Prisma 스키마 오류

```bash
# Prisma Client 재생성
npx prisma generate

# 마이그레이션 초기화
npx prisma migrate reset
```

### 포트 충돌

```bash
# 다른 포트로 실행
PORT=3001 npm run start:dev
```

## 라이센스

MIT

## 참고자료

- [NestJS 공식 문서](https://docs.nestjs.com/)
- [Prisma 공식 문서](https://www.prisma.io/docs/)
- [MySQL 공식 문서](https://dev.mysql.com/doc/)
- [AWS RDS 가격](https://aws.amazon.com/rds/pricing/)
