-- ============================================
-- MySQL I/O 측정 스크립트
-- Handler 통계를 이용한 3가지 쿼리 방식 비교
-- ============================================

USE practice_database;

-- ============================================
-- 1. 측정 결과 저장 테이블 생성
-- ============================================

CREATE TABLE IF NOT EXISTS io_measurement_results (
  id INT AUTO_INCREMENT PRIMARY KEY,
  query_type VARCHAR(50),
  iteration INT,
  handler_read_key BIGINT,
  handler_read_next BIGINT,
  handler_read_rnd_next BIGINT,
  handler_read_prev BIGINT,
  total_io_operations BIGINT,
  execution_time_ms DECIMAL(10,2),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 측정 결과 초기화
DELETE FROM io_measurement_results;

-- ============================================
-- 2. 측정용 변수 정의
-- ============================================

SET @test_lecture_id = 1;
SET @iterations = 100;

-- ============================================
-- 3. Method 1: JOIN 방식 (findFirst)
-- ============================================

TRUNCATE TABLE io_measurement_results;

SELECT '========================================' as '';
SELECT 'Method 1: JOIN 방식 (findFirst with Asset JOIN)' as '';
SELECT '========================================' as '';

SET @iteration = 0;
WHILE @iteration < @iterations DO
  -- Handler 통계 초기화
  FLUSH STATUS;

  -- 쿼리 실행
  SET @start_time = NOW(6);
  SELECT FOUND_ROWS() FROM (
    SELECT 1
    FROM map_course_lecture_asset mcla
    INNER JOIN assets a ON mcla.asset_id = a.id
    WHERE mcla.course_lecture_id = @test_lecture_id
      AND a.type = 1
    LIMIT 1
  ) AS subquery;
  SET @end_time = NOW(6);

  -- Handler 통계 수집
  SET @exec_time = TIMESTAMPDIFF(MICROSECOND, @start_time, @end_time) / 1000.0;

  INSERT INTO io_measurement_results
    (query_type, iteration, handler_read_key, handler_read_next, handler_read_rnd_next, handler_read_prev, execution_time_ms)
  SELECT
    'JOIN_Method' as query_type,
    @iteration + 1,
    CAST(VARIABLE_VALUE AS UNSIGNED) FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_key',
    CAST(VARIABLE_VALUE AS UNSIGNED) FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_next',
    CAST(VARIABLE_VALUE AS UNSIGNED) FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_rnd_next',
    CAST(VARIABLE_VALUE AS UNSIGNED) FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_prev',
    @exec_time;

  SET @iteration = @iteration + 1;
END WHILE;

-- Method 1 결과 표시
SELECT
  'JOIN Method' as query_method,
  COUNT(*) as total_runs,
  ROUND(AVG(handler_read_key), 2) as avg_read_key,
  ROUND(AVG(handler_read_next), 2) as avg_read_next,
  ROUND(AVG(handler_read_rnd_next), 2) as avg_read_rnd_next,
  ROUND(AVG(total_io_operations), 2) as avg_total_io,
  ROUND(AVG(execution_time_ms), 4) as avg_execution_ms,
  ROUND(MIN(execution_time_ms), 4) as min_execution_ms,
  ROUND(MAX(execution_time_ms), 4) as max_execution_ms
FROM io_measurement_results
WHERE query_type = 'JOIN_Method';

-- ============================================
-- 4. Method 2: EXISTS 방식
-- ============================================

SELECT '========================================' as '';
SELECT 'Method 2: EXISTS 방식 (Raw Query with EXISTS)' as '';
SELECT '========================================' as '';

SET @iteration = 0;
WHILE @iteration < @iterations DO
  -- Handler 통계 초기화
  FLUSH STATUS;

  -- 쿼리 실행
  SET @start_time = NOW(6);
  SELECT EXISTS (
    SELECT 1
    FROM map_course_lecture_asset mcla
    INNER JOIN assets a ON mcla.asset_id = a.id
    WHERE mcla.course_lecture_id = @test_lecture_id
      AND a.type = 1
  ) as has_video;
  SET @end_time = NOW(6);

  -- Handler 통계 수집
  SET @exec_time = TIMESTAMPDIFF(MICROSECOND, @start_time, @end_time) / 1000.0;

  INSERT INTO io_measurement_results
    (query_type, iteration, handler_read_key, handler_read_next, handler_read_rnd_next, handler_read_prev, execution_time_ms)
  SELECT
    'EXISTS_Method',
    @iteration + 1,
    CAST(VARIABLE_VALUE AS UNSIGNED) FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_key',
    CAST(VARIABLE_VALUE AS UNSIGNED) FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_next',
    CAST(VARIABLE_VALUE AS UNSIGNED) FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_rnd_next',
    CAST(VARIABLE_VALUE AS UNSIGNED) FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_prev',
    @exec_time;

  SET @iteration = @iteration + 1;
END WHILE;

-- Method 2 결과 표시
SELECT
  'EXISTS Method' as query_method,
  COUNT(*) as total_runs,
  ROUND(AVG(handler_read_key), 2) as avg_read_key,
  ROUND(AVG(handler_read_next), 2) as avg_read_next,
  ROUND(AVG(handler_read_rnd_next), 2) as avg_read_rnd_next,
  ROUND(AVG(total_io_operations), 2) as avg_total_io,
  ROUND(AVG(execution_time_ms), 4) as avg_execution_ms,
  ROUND(MIN(execution_time_ms), 4) as min_execution_ms,
  ROUND(MAX(execution_time_ms), 4) as max_execution_ms
FROM io_measurement_results
WHERE query_type = 'EXISTS_Method';

-- ============================================
-- 5. Method 3: 캐시 컬럼 방식
-- ============================================

SELECT '========================================' as '';
SELECT 'Method 3: 캐시 컬럼 방식 (Simple Column Check)' as '';
SELECT '========================================' as '';

SET @iteration = 0;
WHILE @iteration < @iterations DO
  -- Handler 통계 초기화
  FLUSH STATUS;

  -- 쿼리 실행
  SET @start_time = NOW(6);
  SELECT is_video_asset, is_document_asset
  FROM course_lectures
  WHERE id = @test_lecture_id;
  SET @end_time = NOW(6);

  -- Handler 통계 수집
  SET @exec_time = TIMESTAMPDIFF(MICROSECOND, @start_time, @end_time) / 1000.0;

  INSERT INTO io_measurement_results
    (query_type, iteration, handler_read_key, handler_read_next, handler_read_rnd_next, handler_read_prev, execution_time_ms)
  SELECT
    'Cache_Column_Method',
    @iteration + 1,
    CAST(VARIABLE_VALUE AS UNSIGNED) FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_key',
    CAST(VARIABLE_VALUE AS UNSIGNED) FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_next',
    CAST(VARIABLE_VALUE AS UNSIGNED) FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_rnd_next',
    CAST(VARIABLE_VALUE AS UNSIGNED) FROM performance_schema.session_status WHERE VARIABLE_NAME = 'Handler_read_prev',
    @exec_time;

  SET @iteration = @iteration + 1;
END WHILE;

-- Method 3 결과 표시
SELECT
  'Cache Column Method' as query_method,
  COUNT(*) as total_runs,
  ROUND(AVG(handler_read_key), 2) as avg_read_key,
  ROUND(AVG(handler_read_next), 2) as avg_read_next,
  ROUND(AVG(handler_read_rnd_next), 2) as avg_read_rnd_next,
  ROUND(AVG(total_io_operations), 2) as avg_total_io,
  ROUND(AVG(execution_time_ms), 4) as avg_execution_ms,
  ROUND(MIN(execution_time_ms), 4) as min_execution_ms,
  ROUND(MAX(execution_time_ms), 4) as max_execution_ms
FROM io_measurement_results
WHERE query_type = 'Cache_Column_Method';

-- ============================================
-- 6. 종합 비교 분석
-- ============================================

SELECT '========================================' as '';
SELECT '종합 비교 분석 결과' as '';
SELECT '========================================' as '';

SELECT
  query_type,
  COUNT(*) as test_count,
  ROUND(AVG(handler_read_key), 2) as avg_read_key,
  ROUND(AVG(handler_read_next), 2) as avg_read_next,
  ROUND(AVG(handler_read_rnd_next), 2) as avg_read_rnd_next,
  ROUND(AVG(handler_read_prev), 2) as avg_read_prev,
  ROUND(AVG(total_io_operations), 2) as avg_total_io,
  ROUND(AVG(execution_time_ms), 4) as avg_execution_ms
FROM io_measurement_results
GROUP BY query_type
ORDER BY avg_total_io ASC;

-- ============================================
-- 7. 상세 분석: Handler별 비교
-- ============================================

SELECT '========================================' as '';
SELECT 'Handler별 누적 I/O 비교' as '';
SELECT '========================================' as '';

SELECT
  'Handler_read_key' as metric,
  SUM(CASE WHEN query_type = 'JOIN_Method' THEN handler_read_key ELSE 0 END) as join_total,
  SUM(CASE WHEN query_type = 'EXISTS_Method' THEN handler_read_key ELSE 0 END) as exists_total,
  SUM(CASE WHEN query_type = 'Cache_Column_Method' THEN handler_read_key ELSE 0 END) as cache_total
FROM io_measurement_results
UNION ALL
SELECT
  'Handler_read_next',
  SUM(CASE WHEN query_type = 'JOIN_Method' THEN handler_read_next ELSE 0 END),
  SUM(CASE WHEN query_type = 'EXISTS_Method' THEN handler_read_next ELSE 0 END),
  SUM(CASE WHEN query_type = 'Cache_Column_Method' THEN handler_read_next ELSE 0 END)
FROM io_measurement_results
UNION ALL
SELECT
  'Handler_read_rnd_next',
  SUM(CASE WHEN query_type = 'JOIN_Method' THEN handler_read_rnd_next ELSE 0 END),
  SUM(CASE WHEN query_type = 'EXISTS_Method' THEN handler_read_rnd_next ELSE 0 END),
  SUM(CASE WHEN query_type = 'Cache_Column_Method' THEN handler_read_rnd_next ELSE 0 END)
FROM io_measurement_results
UNION ALL
SELECT
  '전체 I/O 합계',
  SUM(CASE WHEN query_type = 'JOIN_Method' THEN total_io_operations ELSE 0 END),
  SUM(CASE WHEN query_type = 'EXISTS_Method' THEN total_io_operations ELSE 0 END),
  SUM(CASE WHEN query_type = 'Cache_Column_Method' THEN total_io_operations ELSE 0 END)
FROM io_measurement_results;

-- ============================================
-- 8. 성능 비율 계산
-- ============================================

SELECT '========================================' as '';
SELECT '성능 개선율 계산 (캐시 컬럼 기준)' as '';
SELECT '========================================' as '';

SELECT
  CONCAT(
    'JOIN → 캐시 컬럼: ',
    ROUND(((join_avg - cache_avg) / cache_avg * 100), 2), '%'
  ) as improvement_rate
FROM (
  SELECT
    (SELECT ROUND(AVG(total_io_operations), 2) FROM io_measurement_results WHERE query_type = 'JOIN_Method') as join_avg,
    (SELECT ROUND(AVG(total_io_operations), 2) FROM io_measurement_results WHERE query_type = 'Cache_Column_Method') as cache_avg
) sub
UNION ALL
SELECT
  CONCAT(
    'EXISTS → 캐시 컬럼: ',
    ROUND(((exists_avg - cache_avg) / cache_avg * 100), 2), '%'
  ) as improvement_rate
FROM (
  SELECT
    (SELECT ROUND(AVG(total_io_operations), 2) FROM io_measurement_results WHERE query_type = 'EXISTS_Method') as exists_avg,
    (SELECT ROUND(AVG(total_io_operations), 2) FROM io_measurement_results WHERE query_type = 'Cache_Column_Method') as cache_avg
) sub;

-- ============================================
-- 9. 실제 쿼리 실행 예시
-- ============================================

SELECT '========================================' as '';
SELECT '실제 쿼리 실행 예시' as '';
SELECT '========================================' as '';

SELECT '--- Method 1: JOIN 방식 ---' as query_example;
SELECT mcla.id, mcla.course_lecture_id, a.id as asset_id, a.type
FROM map_course_lecture_asset mcla
INNER JOIN assets a ON mcla.asset_id = a.id
WHERE mcla.course_lecture_id = 1 AND a.type = 1;

SELECT '--- Method 2: EXISTS 방식 ---' as query_example;
SELECT EXISTS (
  SELECT 1
  FROM map_course_lecture_asset mcla
  INNER JOIN assets a ON mcla.asset_id = a.id
  WHERE mcla.course_lecture_id = 1 AND a.type = 1
) as has_video;

SELECT '--- Method 3: 캐시 컬럼 방식 ---' as query_example;
SELECT id, is_video_asset, is_document_asset
FROM course_lectures
WHERE id = 1;
