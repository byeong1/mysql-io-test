import { Controller, Get, Query } from '@nestjs/common';
import { IOMeasurementService, IOStats } from './io-measurement.service';

@Controller('io-measurement')
export class IOMeasurementController {
  constructor(private readonly ioMeasurementService: IOMeasurementService) {}

  /**
   * 단일 방식 측정: JOIN 방식
   * GET /io-measurement/join?courseId=1
   */
  @Get('join')
  async measureJoin(
    @Query('courseId') courseId?: string,
  ) {
    const result = await this.ioMeasurementService.measureJoinMethod(
      parseInt(courseId || '1', 10),
    );

    return {
      status: 'success',
      data: result,
    };
  }

  /**
   * 단일 방식 측정: EXISTS 방식
   * GET /io-measurement/exists?courseId=1
   */
  @Get('exists')
  async measureExists(
    @Query('courseId') courseId?: string,
  ) {
    const result = await this.ioMeasurementService.measureExistsMethod(
      parseInt(courseId || '1', 10),
    );

    return {
      status: 'success',
      data: result,
    };
  }

  /**
   * 단일 방식 측정: 캐시 컬럼 방식
   * GET /io-measurement/cache?courseId=1
   */
  @Get('cache')
  async measureCache(
    @Query('courseId') courseId?: string,
  ) {
    const result = await this.ioMeasurementService.measureCacheColumnMethod(
      parseInt(courseId || '1', 10),
    );

    return {
      status: 'success',
      data: result,
    };
  }

  /**
   * 단일 방식 측정: Raw Query 방식 (1개 쿼리)
   * GET /io-measurement/rawquery?courseId=1
   */
  @Get('rawquery')
  async measureRawQuery(
    @Query('courseId') courseId?: string,
  ) {
    const result = await this.ioMeasurementService.measureRawQueryMethod(
      parseInt(courseId || '1', 10),
    );

    return {
      status: 'success',
      data: result,
    };
  }

  /**
   * Raw Query EXISTS 방식 측정
   * GET /io-measurement/rawexists?courseId=1
   */
  @Get('rawexists')
  async measureRawQueryExists(
    @Query('courseId') courseId?: string,
  ) {
    const result = await this.ioMeasurementService.measureRawQueryExistsMethod(
      parseInt(courseId || '1', 10),
    );

    return {
      status: 'success',
      data: result,
    };
  }

  /**
   * CourseLectures만 조회 (Prisma ORM)
   * GET /io-measurement/course-lectures-only?courseId=1
   */
  @Get('course-lectures-only')
  async measureCourseLecturesOnly(
    @Query('courseId') courseId?: string,
  ) {
    const result = await this.ioMeasurementService.measureCourseLecturesOnly(
      parseInt(courseId || '1', 10),
    );

    return {
      status: 'success',
      data: result,
    };
  }

  /**
   * CourseLectures만 조회 (Raw Query)
   * GET /io-measurement/course-lectures-raw-only?courseId=1
   */
  @Get('course-lectures-raw-only')
  async measureCourseLecturesRawOnly(
    @Query('courseId') courseId?: string,
  ) {
    const result = await this.ioMeasurementService.measureCourseLecturesRawOnly(
      parseInt(courseId || '1', 10),
    );

    return {
      status: 'success',
      data: result,
    };
  }

  /**
   * 전체 비교 측정
   * GET /io-measurement/compare?courseId=1
   */
  @Get('compare')
  async compareAll(
    @Query('courseId') courseId?: string,
  ) {
    const results = await Promise.all([
      this.ioMeasurementService.measureJoinMethod(
        parseInt(courseId || '1', 10),
      ),
      this.ioMeasurementService.measureExistsMethod(
        parseInt(courseId || '1', 10),
      ),
      this.ioMeasurementService.measureCacheColumnMethod(
        parseInt(courseId || '1', 10),
      ),
    ]);

    const [joinResult, existsResult, cacheResult] = results;

    return {
      status: 'success',
      data: {
        methods: [joinResult, existsResult, cacheResult],
        comparison: {
          joinVsCache: {
            diskReadReduction: (
              ((joinResult.actualDiskReads - cacheResult.actualDiskReads) / joinResult.actualDiskReads) * 100
            ).toFixed(2) + '%',
            speedup: (joinResult.executionTimeMs / cacheResult.executionTimeMs).toFixed(2) + 'x',
          },
          existsVsCache: {
            diskReadReduction: (
              ((existsResult.actualDiskReads - cacheResult.actualDiskReads) / existsResult.actualDiskReads) * 100
            ).toFixed(2) + '%',
            speedup: (existsResult.executionTimeMs / cacheResult.executionTimeMs).toFixed(2) + 'x',
          },
        },
      },
    };
  }

  /**
   * Test 테이블 조회
   * GET /io-measurement/test
   */
  @Get('test')
  async getTest() {
    const data = await this.ioMeasurementService.getAllTests();
    return {
      status: 'success',
      data,
    };
  }
}
