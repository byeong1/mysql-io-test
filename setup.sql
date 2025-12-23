-- ============================================
-- MySQL I/O 측정 테스트 환경 구성
-- ============================================

-- 데이터베이스 선택
USE practice_database;

-- ============================================
-- 1. 테이블 생성
-- ============================================

-- CourseLectures 테이블
CREATE TABLE IF NOT EXISTS course_lectures (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  course_id INT UNSIGNED NOT NULL,
  sequence INT UNSIGNED NOT NULL,
  title VARCHAR(100) NULL,
  is_video_asset TINYINT DEFAULT 0,
  is_document_asset TINYINT DEFAULT 0,
  created_at TIMESTAMP(0) DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP(0) DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP(0) NULL,

  INDEX idx_course_id (course_id),
  INDEX idx_sequence (sequence)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Assets 테이블
CREATE TABLE IF NOT EXISTS assets (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  url LONGTEXT NOT NULL,
  type TINYINT DEFAULT 1 COMMENT '1=VIDEO, 2=DOCUMENT',
  created_at TIMESTAMP(0) DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP(0) DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP(0) NULL,

  INDEX idx_type (type),
  INDEX idx_deleted_at (deleted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- MapCourseLectureAsset 테이블
CREATE TABLE IF NOT EXISTS map_course_lecture_asset (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  course_lecture_id INT UNSIGNED NOT NULL,
  asset_id INT UNSIGNED NOT NULL,
  created_at TIMESTAMP(0) DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP(0) DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP(0) NULL,

  UNIQUE KEY uk_course_lecture_asset (course_lecture_id, asset_id),
  INDEX idx_course_lecture_id (course_lecture_id),
  INDEX idx_asset_id (asset_id),
  INDEX idx_deleted_at (deleted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- 2. 더미 데이터 삽입
-- ============================================

-- 데이터 삭제 (재실행 시 중복 방지)
DELETE FROM map_course_lecture_asset;
DELETE FROM course_lectures;
DELETE FROM assets;

-- Assets 삽입: 총 60건 (VIDEO 10개, DOCUMENT 50개)
INSERT INTO assets (url, type) VALUES
-- VIDEO Assets (type = 1)
('https://example.com/videos/lecture_1.mp4', 1),
('https://example.com/videos/lecture_2.mp4', 1),
('https://example.com/videos/lecture_3.mp4', 1),
('https://example.com/videos/lecture_4.mp4', 1),
('https://example.com/videos/lecture_5.mp4', 1),
('https://example.com/videos/lecture_6.mp4', 1),
('https://example.com/videos/lecture_7.mp4', 1),
('https://example.com/videos/lecture_8.mp4', 1),
('https://example.com/videos/lecture_9.mp4', 1),
('https://example.com/videos/lecture_10.mp4', 1),
-- DOCUMENT Assets (type = 2)
('https://example.com/docs/lecture_1_doc_1.pdf', 2),
('https://example.com/docs/lecture_1_doc_2.pdf', 2),
('https://example.com/docs/lecture_1_doc_3.pdf', 2),
('https://example.com/docs/lecture_1_doc_4.pdf', 2),
('https://example.com/docs/lecture_1_doc_5.pdf', 2),
('https://example.com/docs/lecture_2_doc_1.pdf', 2),
('https://example.com/docs/lecture_2_doc_2.pdf', 2),
('https://example.com/docs/lecture_2_doc_3.pdf', 2),
('https://example.com/docs/lecture_2_doc_4.pdf', 2),
('https://example.com/docs/lecture_2_doc_5.pdf', 2),
('https://example.com/docs/lecture_3_doc_1.pdf', 2),
('https://example.com/docs/lecture_3_doc_2.pdf', 2),
('https://example.com/docs/lecture_3_doc_3.pdf', 2),
('https://example.com/docs/lecture_3_doc_4.pdf', 2),
('https://example.com/docs/lecture_3_doc_5.pdf', 2),
('https://example.com/docs/lecture_4_doc_1.pdf', 2),
('https://example.com/docs/lecture_4_doc_2.pdf', 2),
('https://example.com/docs/lecture_4_doc_3.pdf', 2),
('https://example.com/docs/lecture_4_doc_4.pdf', 2),
('https://example.com/docs/lecture_4_doc_5.pdf', 2),
('https://example.com/docs/lecture_5_doc_1.pdf', 2),
('https://example.com/docs/lecture_5_doc_2.pdf', 2),
('https://example.com/docs/lecture_5_doc_3.pdf', 2),
('https://example.com/docs/lecture_5_doc_4.pdf', 2),
('https://example.com/docs/lecture_5_doc_5.pdf', 2),
('https://example.com/docs/lecture_6_doc_1.pdf', 2),
('https://example.com/docs/lecture_6_doc_2.pdf', 2),
('https://example.com/docs/lecture_6_doc_3.pdf', 2),
('https://example.com/docs/lecture_6_doc_4.pdf', 2),
('https://example.com/docs/lecture_6_doc_5.pdf', 2),
('https://example.com/docs/lecture_7_doc_1.pdf', 2),
('https://example.com/docs/lecture_7_doc_2.pdf', 2),
('https://example.com/docs/lecture_7_doc_3.pdf', 2),
('https://example.com/docs/lecture_7_doc_4.pdf', 2),
('https://example.com/docs/lecture_7_doc_5.pdf', 2),
('https://example.com/docs/lecture_8_doc_1.pdf', 2),
('https://example.com/docs/lecture_8_doc_2.pdf', 2),
('https://example.com/docs/lecture_8_doc_3.pdf', 2),
('https://example.com/docs/lecture_8_doc_4.pdf', 2),
('https://example.com/docs/lecture_8_doc_5.pdf', 2),
('https://example.com/docs/lecture_9_doc_1.pdf', 2),
('https://example.com/docs/lecture_9_doc_2.pdf', 2),
('https://example.com/docs/lecture_9_doc_3.pdf', 2),
('https://example.com/docs/lecture_9_doc_4.pdf', 2),
('https://example.com/docs/lecture_9_doc_5.pdf', 2),
('https://example.com/docs/lecture_10_doc_1.pdf', 2),
('https://example.com/docs/lecture_10_doc_2.pdf', 2),
('https://example.com/docs/lecture_10_doc_3.pdf', 2),
('https://example.com/docs/lecture_10_doc_4.pdf', 2),
('https://example.com/docs/lecture_10_doc_5.pdf', 2);

-- CourseLectures 삽입: 총 10건
INSERT INTO course_lectures (course_id, sequence, title, is_video_asset, is_document_asset) VALUES
(1, 1, 'Lecture 1: Introduction', 1, 1),
(1, 2, 'Lecture 2: Basics', 1, 1),
(1, 3, 'Lecture 3: Advanced', 1, 1),
(1, 4, 'Lecture 4: Practice', 1, 1),
(1, 5, 'Lecture 5: Summary', 1, 1),
(1, 6, 'Lecture 6: Review', 1, 1),
(1, 7, 'Lecture 7: Deep Dive', 1, 1),
(1, 8, 'Lecture 8: Projects', 1, 1),
(1, 9, 'Lecture 9: Best Practices', 1, 1),
(1, 10, 'Lecture 10: Conclusion', 1, 1);

-- MapCourseLectureAsset 삽입: 총 60건
-- Lecture 1: Video(1) + Documents(11-15)
INSERT INTO map_course_lecture_asset (course_lecture_id, asset_id) VALUES
(1, 1), (1, 11), (1, 12), (1, 13), (1, 14), (1, 15);

-- Lecture 2: Video(2) + Documents(16-20)
INSERT INTO map_course_lecture_asset (course_lecture_id, asset_id) VALUES
(2, 2), (2, 16), (2, 17), (2, 18), (2, 19), (2, 20);

-- Lecture 3: Video(3) + Documents(21-25)
INSERT INTO map_course_lecture_asset (course_lecture_id, asset_id) VALUES
(3, 3), (3, 21), (3, 22), (3, 23), (3, 24), (3, 25);

-- Lecture 4: Video(4) + Documents(26-30)
INSERT INTO map_course_lecture_asset (course_lecture_id, asset_id) VALUES
(4, 4), (4, 26), (4, 27), (4, 28), (4, 29), (4, 30);

-- Lecture 5: Video(5) + Documents(31-35)
INSERT INTO map_course_lecture_asset (course_lecture_id, asset_id) VALUES
(5, 5), (5, 31), (5, 32), (5, 33), (5, 34), (5, 35);

-- Lecture 6: Video(6) + Documents(36-40)
INSERT INTO map_course_lecture_asset (course_lecture_id, asset_id) VALUES
(6, 6), (6, 36), (6, 37), (6, 38), (6, 39), (6, 40);

-- Lecture 7: Video(7) + Documents(41-45)
INSERT INTO map_course_lecture_asset (course_lecture_id, asset_id) VALUES
(7, 7), (7, 41), (7, 42), (7, 43), (7, 44), (7, 45);

-- Lecture 8: Video(8) + Documents(46-50)
INSERT INTO map_course_lecture_asset (course_lecture_id, asset_id) VALUES
(8, 8), (8, 46), (8, 47), (8, 48), (8, 49), (8, 50);

-- Lecture 9: Video(9) + Documents(51-55)
INSERT INTO map_course_lecture_asset (course_lecture_id, asset_id) VALUES
(9, 9), (9, 51), (9, 52), (9, 53), (9, 54), (9, 55);

-- Lecture 10: Video(10) + Documents(56-60)
INSERT INTO map_course_lecture_asset (course_lecture_id, asset_id) VALUES
(10, 10), (10, 56), (10, 57), (10, 58), (10, 59), (10, 60);

-- ============================================
-- 3. 테이블 상태 확인
-- ============================================

SELECT '=== Course Lectures ===' as info;
SELECT COUNT(*) as total_lectures,
       SUM(is_video_asset) as has_video_count,
       SUM(is_document_asset) as has_document_count
FROM course_lectures;

SELECT '=== Assets ===' as info;
SELECT type, COUNT(*) as count
FROM assets
GROUP BY type
UNION ALL
SELECT 'total', COUNT(*) FROM assets;

SELECT '=== Mappings ===' as info;
SELECT COUNT(*) as total_mappings FROM map_course_lecture_asset;
