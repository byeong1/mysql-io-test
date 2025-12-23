-- ============================================
-- MySQL I/O 측정 스크립트 (간편 버전)
-- Handler 통계를 이용한 3가지 쿼리 방식 비교
-- ============================================

USE practice_database;

-- ============================================
-- 1. 측정용 변수 설정
-- ============================================

SET @test_lecture_id = 1;
SET @test_iterations = 50;

-- ============================================
-- 2. Method 1: JOIN 방식 측정
-- ============================================

SELECT '
========================================
Method 1: JOIN 방식 (findFirst)
========================================' as '';

-- Handler 통계 초기화
FLUSH STATUS;

SET @i = 0;
WHILE @i < @test_iterations DO
  SELECT 1 FROM (
    SELECT mcla.id, a.type
    FROM map_course_lecture_asset mcla
    INNER JOIN assets a ON mcla.asset_id = a.id
    WHERE mcla.course_lecture_id = @test_lecture_id
      AND a.type = 1
    LIMIT 1
  ) AS t;
  SET @i = @i + 1;
END WHILE;

SELECT 'JOIN 방식 - Handler 통계:' as metric;
SHOW SESSION STATUS LIKE 'Handler%';

-- 결과 저장
SET @join_read_key = (SELECT VARIABLE_VALUE FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_key');
SET @join_read_next = (SELECT VARIABLE_VALUE FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_next');
SET @join_read_rnd_next = (SELECT VARIABLE_VALUE FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_rnd_next');

-- ============================================
-- 3. Method 2: EXISTS 방식 측정
-- ============================================

SELECT '
========================================
Method 2: EXISTS 방식
========================================' as '';

-- Handler 통계 초기화
FLUSH STATUS;

SET @i = 0;
WHILE @i < @test_iterations DO
  SELECT EXISTS (
    SELECT 1
    FROM map_course_lecture_asset mcla
    INNER JOIN assets a ON mcla.asset_id = a.id
    WHERE mcla.course_lecture_id = @test_lecture_id
      AND a.type = 1
  ) as has_video;
  SET @i = @i + 1;
END WHILE;

SELECT 'EXISTS 방식 - Handler 통계:' as metric;
SHOW SESSION STATUS LIKE 'Handler%';

-- 결과 저장
SET @exists_read_key = (SELECT VARIABLE_VALUE FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_key');
SET @exists_read_next = (SELECT VARIABLE_VALUE FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_next');
SET @exists_read_rnd_next = (SELECT VARIABLE_VALUE FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_rnd_next');

-- ============================================
-- 4. Method 3: 캐시 컬럼 방식 측정
-- ============================================

SELECT '
========================================
Method 3: 캐시 컬럼 방식
========================================' as '';

-- Handler 통계 초기화
FLUSH STATUS;

SET @i = 0;
WHILE @i < @test_iterations DO
  SELECT is_video_asset, is_document_asset
  FROM course_lectures
  WHERE id = @test_lecture_id;
  SET @i = @i + 1;
END WHILE;

SELECT 'CACHE 방식 - Handler 통계:' as metric;
SHOW SESSION STATUS LIKE 'Handler%';

-- 결과 저장
SET @cache_read_key = (SELECT VARIABLE_VALUE FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_key');
SET @cache_read_next = (SELECT VARIABLE_VALUE FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_next');
SET @cache_read_rnd_next = (SELECT VARIABLE_VALUE FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_rnd_next');

-- ============================================
-- 5. 종합 비교 분석
-- ============================================

SELECT '
========================================
종합 비교 분석 결과
========================================' as '';

-- 임시 테이블에 결과 저장
CREATE TEMPORARY TABLE comparison_results (
  method VARCHAR(50),
  iterations INT,
  handler_read_key BIGINT,
  handler_read_next BIGINT,
  handler_read_rnd_next BIGINT,
  total_io_operations BIGINT
);

INSERT INTO comparison_results VALUES
('JOIN 방식', @test_iterations, @join_read_key, @join_read_next, @join_read_rnd_next,
  CAST(@join_read_key AS SIGNED) + CAST(@join_read_next AS SIGNED) + CAST(@join_read_rnd_next AS SIGNED)),
('EXISTS 방식', @test_iterations, @exists_read_key, @exists_read_next, @exists_read_rnd_next,
  CAST(@exists_read_key AS SIGNED) + CAST(@exists_read_next AS SIGNED) + CAST(@exists_read_rnd_next AS SIGNED)),
('캐시 컬럼 방식', @test_iterations, @cache_read_key, @cache_read_next, @cache_read_rnd_next,
  CAST(@cache_read_key AS SIGNED) + CAST(@cache_read_next AS SIGNED) + CAST(@cache_read_rnd_next AS SIGNED));

SELECT
  method,
  iterations,
  handler_read_key as read_key_total,
  ROUND(handler_read_key / iterations, 2) as read_key_per_query,
  handler_read_next as read_next_total,
  ROUND(handler_read_next / iterations, 2) as read_next_per_query,
  handler_read_rnd_next as read_rnd_next_total,
  ROUND(handler_read_rnd_next / iterations, 2) as read_rnd_next_per_query,
  total_io_operations as total_io,
  ROUND(total_io_operations / iterations, 2) as total_io_per_query
FROM comparison_results
ORDER BY total_io_operations ASC;

-- ============================================
-- 6. I/O 감소율 계산
-- ============================================

SELECT '
========================================
I/O 감소율 계산 (캐시 컬럼 기준)
========================================' as '';

SELECT
  '조회 방식별 I/O 효율성' as comparison,
  CONCAT(
    'JOIN 대비 캐시 컬럼: ',
    ROUND(
      (CAST(@join_read_key AS SIGNED) - CAST(@cache_read_key AS SIGNED)) /
      CAST(@join_read_key AS SIGNED) * 100
    , 2), '% 감소'
  ) as efficiency_1,
  CONCAT(
    'EXISTS 대비 캐시 컬럼: ',
    ROUND(
      (CAST(@exists_read_key AS SIGNED) - CAST(@cache_read_key AS SIGNED)) /
      CAST(@exists_read_key AS SIGNED) * 100
    , 2), '% 감소'
  ) as efficiency_2,
  CONCAT(
    '전체 I/O 기준 (JOIN): ',
    ROUND(
      ((CAST(@join_read_key AS SIGNED) + CAST(@join_read_next AS SIGNED) + CAST(@join_read_rnd_next AS SIGNED)) -
       (CAST(@cache_read_key AS SIGNED) + CAST(@cache_read_next AS SIGNED) + CAST(@cache_read_rnd_next AS SIGNED))) /
      (CAST(@join_read_key AS SIGNED) + CAST(@join_read_next AS SIGNED) + CAST(@join_read_rnd_next AS SIGNED)) * 100
    , 2), '% 감소'
  ) as efficiency_total;

-- ============================================
-- 7. 인덱스 활용률 분석
-- ============================================

SELECT '
========================================
인덱스 활용률 분석
========================================' as '';

SELECT
  method,
  CASE
    WHEN handler_read_key > 0 AND (handler_read_rnd_next > 0 OR handler_read_next > 0)
      THEN CONCAT(ROUND(handler_read_key / (handler_read_key + handler_read_next + handler_read_rnd_next) * 100, 2), '%')
    WHEN handler_read_key > 0
      THEN '100%'
    ELSE '0%'
  END as index_utilization_rate,
  CASE
    WHEN handler_read_rnd_next > 0 THEN 'Full Table Scan (높음)'
    WHEN handler_read_next > 0 THEN 'Index Sequential (중간)'
    WHEN handler_read_key > 0 THEN 'Index Seek (낮음 - 최적)'
    ELSE 'Not Applicable'
  END as scan_type
FROM comparison_results;

-- ============================================
-- 8. AWS RDS 비용 추정
-- ============================================

SELECT '
========================================
AWS RDS I/O 비용 추정 (1,000회 호출 기준)
========================================' as '';

-- AWS RDS I/O: $0.2 per 1M requests
SET @aws_io_cost_per_million = 0.2;
SET @multiplier = 1000 / @test_iterations;

SELECT
  method,
  ROUND(total_io_operations * @multiplier) as estimated_io_1000_calls,
  ROUND(total_io_operations * @multiplier / 1000000 * @aws_io_cost_per_million, 4) as estimated_cost_usd,
  ROUND(total_io_operations * @multiplier / 1000000 * @aws_io_cost_per_million * 30, 2) as estimated_monthly_cost_usd
FROM comparison_results
ORDER BY estimated_cost_usd ASC;

-- ============================================
-- 9. 쿼리 실행 예시 및 검증
-- ============================================

SELECT '
========================================
실제 쿼리 실행 결과 검증
========================================' as '';

SELECT '1. JOIN 방식 결과:' as test;
SELECT mcla.id, mcla.course_lecture_id, a.id as asset_id, a.type, a.url
FROM map_course_lecture_asset mcla
INNER JOIN assets a ON mcla.asset_id = a.id
WHERE mcla.course_lecture_id = 1 AND a.type = 1;

SELECT '2. EXISTS 방식 결과:' as test;
SELECT EXISTS (
  SELECT 1
  FROM map_course_lecture_asset mcla
  INNER JOIN assets a ON mcla.asset_id = a.id
  WHERE mcla.course_lecture_id = 1 AND a.type = 1
) as has_video;

SELECT '3. 캐시 컬럼 방식 결과:' as test;
SELECT id, course_id, is_video_asset, is_document_asset
FROM course_lectures
WHERE id = 1;

-- ============================================
-- 정리
-- ============================================

DROP TEMPORARY TABLE IF EXISTS comparison_results;

SELECT '
========================================
테스트 완료
========================================' as '';
