import { Injectable } from "@nestjs/common";
import { PrismaService } from "../prisma/prisma.service";

export interface IOStats {
    method: string;
    iterations: number;
    executionTimeMs: number;
    actualDiskReads: number;
}

@Injectable()
export class IOMeasurementService {
    constructor(private readonly prisma: PrismaService) {}

    /**
     * Method 1: JOIN 방식
     * courseLectures → mapCourseLectureAsset → assets 조회 (type 1, 2 각각 조회)
     */
    async measureJoinMethod(courseId: number): Promise<IOStats> {
        const startDiskReads = await this.getActualDiskReads();
        const startTime = Date.now();

        // Type 1 조회
        await this.prisma.courseLectures.findMany({
            where: { courseId: courseId },
            include: {
                mapCourseLectureAssets: {
                    where: {
                        asset: {
                            type: 1,
                        },
                    },
                    include: {
                        asset: true,
                    },
                },
            },
        });

        const midDiskReads = await this.getActualDiskReads();
        console.log("1차 I/O:", midDiskReads - startDiskReads);

        // Type 2 조회
        await this.prisma.courseLectures.findMany({
            where: { courseId: courseId },
            include: {
                mapCourseLectureAssets: {
                    where: {
                        asset: {
                            type: 2,
                        },
                    },
                    include: {
                        asset: true,
                    },
                },
            },
        });

        const endTime = Date.now();

        const endDiskReads = await this.getActualDiskReads();
        console.log("2차 I/O:", endDiskReads - midDiskReads);

        const actualDiskReads = Math.max(0, endDiskReads - startDiskReads);

        return {
            method: "JOIN",
            iterations: 1,
            executionTimeMs: endTime - startTime,
            actualDiskReads,
        };
    }

    /**
     * Method 2: EXISTS 방식 (Prisma ORM)
     * courseLectures에서 조회하여 mapCourseLectureAssets 확인 (type 1, 2 각각 조회)
     */
    async measureExistsMethod(courseId: number): Promise<IOStats> {
        const startDiskReads = await this.getActualDiskReads();
        const startTime = Date.now();

        // Type 1 조회
        await this.prisma.courseLectures.findMany({
            where: { courseId: courseId },
            select: {
                id: true,
                mapCourseLectureAssets: {
                    where: {
                        asset: {
                            type: 1,
                        },
                    },
                    select: {
                        id: true,
                    },
                },
            },
        });

        // Type 2 조회
        await this.prisma.courseLectures.findMany({
            where: { courseId: courseId },
            select: {
                id: true,
                mapCourseLectureAssets: {
                    where: {
                        asset: {
                            type: 2,
                        },
                    },
                    select: {
                        id: true,
                    },
                },
            },
        });

        const endTime = Date.now();
        const endDiskReads = await this.getActualDiskReads();
        const actualDiskReads = Math.max(0, endDiskReads - startDiskReads);

        return {
            method: "EXISTS",
            iterations: 1,
            executionTimeMs: endTime - startTime,
            actualDiskReads,
        };
    }

    /**
     * Method 3: 캐시 컬럼 방식
     * findMany으로 직접 조회 (type 1, 2 각각 조회)
     */
    async measureCacheColumnMethod(courseId: number): Promise<IOStats> {
        const startDiskReads = await this.getActualDiskReads();
        const startTime = Date.now();

        // Type 1 (Video) 조회
        await this.prisma.courseLectures.findMany({
            where: { courseId: courseId },
            select: { isVideoAsset: true },
        });

        // Type 2 (Document) 조회
        await this.prisma.courseLectures.findMany({
            where: { courseId: courseId },
            select: { isDocumentAsset: true },
        });

        const endTime = Date.now();
        const endDiskReads = await this.getActualDiskReads();
        const actualDiskReads = Math.max(0, endDiskReads - startDiskReads);

        return {
            method: "CACHE_COLUMN",
            iterations: 1,
            executionTimeMs: endTime - startTime,
            actualDiskReads,
        };
    }

    /**
     * Method 4: Raw Query 방식 (1개 쿼리)
     * 하나의 JOIN 쿼리로 courseLectures + mapCourseLectureAssets + assets 조회
     */
    async measureRawQueryMethod(courseId: number): Promise<IOStats> {
        const startDiskReads = await this.getActualDiskReads();
        const startTime = Date.now();

        // Type 1 조회 (1개 쿼리)
        await this.prisma.$queryRaw`
            SELECT
                cl.id, cl.courseId, cl.sequence, cl.title,
                mcla.id as mapId, mcla.assetId,
                a.id as assetId, a.url, a.type
            FROM course_lectures cl
            LEFT JOIN map_course_lecture_asset mcla ON cl.id = mcla.courseLectureId
            LEFT JOIN assets a ON mcla.assetId = a.id
            WHERE cl.courseId = ${courseId} AND a.type = 1
        `;

        const midDiskReads = await this.getActualDiskReads();
        console.log("1차 I/O:", midDiskReads - startDiskReads);

        // Type 2 조회 (1개 쿼리)
        await this.prisma.$queryRaw`
            SELECT
                cl.id, cl.courseId, cl.sequence, cl.title,
                mcla.id as mapId, mcla.assetId,
                a.id as assetId, a.url, a.type
            FROM course_lectures cl
            LEFT JOIN map_course_lecture_asset mcla ON cl.id = mcla.courseLectureId
            LEFT JOIN assets a ON mcla.assetId = a.id
            WHERE cl.courseId = ${courseId} AND a.type = 2
        `;

        const endTime = Date.now();

        const endDiskReads = await this.getActualDiskReads();
        console.log("2차 I/O:", endDiskReads - midDiskReads);

        const actualDiskReads = Math.max(0, endDiskReads - startDiskReads);

        return {
            method: "RAW_QUERY",
            iterations: 1,
            executionTimeMs: endTime - startTime,
            actualDiskReads,
        };
    }

    /**
     * Method 5: EXISTS 방식 (Raw Query)
     * SELECT EXISTS로 자산 존재 여부만 확인 (컬럼 데이터 미로드)
     */
    async measureRawQueryExistsMethod(courseId: number): Promise<IOStats> {
        const startDiskReads = await this.getActualDiskReads();
        const startTime = Date.now();

        // Type 1 존재 확인 (EXISTS만 사용)
        await this.prisma.$queryRaw`
            SELECT EXISTS(
                SELECT 1 FROM course_lectures cl
                WHERE cl.courseId = ${courseId}
                AND EXISTS (
                    SELECT 1 FROM map_course_lecture_asset mcla
                    WHERE mcla.courseLectureId = cl.id
                    AND EXISTS (
                        SELECT 1 FROM assets a
                        WHERE a.id = mcla.assetId
                        AND a.type = 1
                    )
                )
            ) as hasType1Assets
        `;

        const midDiskReads = await this.getActualDiskReads();
        console.log("1차 I/O:", midDiskReads - startDiskReads);

        // Type 2 존재 확인 (EXISTS만 사용)
        await this.prisma.$queryRaw`
            SELECT EXISTS(
                SELECT 1 FROM course_lectures cl
                WHERE cl.courseId = ${courseId}
                AND EXISTS (
                    SELECT 1 FROM map_course_lecture_asset mcla
                    WHERE mcla.courseLectureId = cl.id
                    AND EXISTS (
                        SELECT 1 FROM assets a
                        WHERE a.id = mcla.assetId
                        AND a.type = 2
                    )
                )
            ) as hasType2Assets
        `;

        const endTime = Date.now();
        const endDiskReads = await this.getActualDiskReads();

        console.log("2차 I/O:", endDiskReads - midDiskReads);

        const actualDiskReads = Math.max(0, endDiskReads - startDiskReads);

        return {
            method: "RAW_EXISTS",
            iterations: 1,
            executionTimeMs: endTime - startTime,
            actualDiskReads,
        };
    }

    /**
     * CourseLectures만 조회 (Prisma ORM)
     */
    async measureCourseLecturesOnly(courseId: number): Promise<IOStats> {
        const startDiskReads = await this.getActualDiskReads();
        const startTime = Date.now();

        await this.prisma.courseLectures.findMany({
            where: { courseId: courseId },
        });

        const endTime = Date.now();
        const endDiskReads = await this.getActualDiskReads();
        const actualDiskReads = Math.max(0, endDiskReads - startDiskReads);

        return {
            method: "COURSE_LECTURES_ONLY",
            iterations: 1,
            executionTimeMs: endTime - startTime,
            actualDiskReads,
        };
    }

    /**
     * CourseLectures만 조회 (Raw Query)
     */
    async measureCourseLecturesRawOnly(courseId: number): Promise<IOStats> {
        const startDiskReads = await this.getActualDiskReads();
        const startTime = Date.now();

        await this.prisma.$queryRaw`
            SELECT id, courseId, sequence, title, isVideoAsset, isDocumentAsset, createdAt, updatedAt, deletedAt
            FROM course_lectures
            WHERE courseId = ${courseId}
        `;

        const endTime = Date.now();
        const endDiskReads = await this.getActualDiskReads();
        const actualDiskReads = Math.max(0, endDiskReads - startDiskReads);

        return {
            method: "COURSE_LECTURES_RAW_ONLY",
            iterations: 1,
            executionTimeMs: endTime - startTime,
            actualDiskReads,
        };
    }

    /**
     * 모든 측정 메서드 실행 및 비교 (모든 type 조회)
     */
    async runComparison(lectureId: number = 1): Promise<{
        joinResults: IOStats;
        existsResults: IOStats;
        cacheResults: IOStats;
        comparison: object;
    }> {
        const results = await Promise.all([
            this.measureJoinMethod(lectureId),
            this.measureExistsMethod(lectureId),
            this.measureCacheColumnMethod(lectureId),
        ]);

        const [joinResults, existsResults, cacheResults] = results;

        return {
            joinResults,
            existsResults,
            cacheResults,
            comparison: {
                joinVsCache: {
                    diskReadReduction:
                        (
                            ((joinResults.actualDiskReads - cacheResults.actualDiskReads) /
                                joinResults.actualDiskReads) *
                            100
                        ).toFixed(2) + "%",
                    speedup: (joinResults.executionTimeMs / cacheResults.executionTimeMs).toFixed(2) + "x",
                },
                existsVsCache: {
                    diskReadReduction:
                        (
                            ((existsResults.actualDiskReads - cacheResults.actualDiskReads) /
                                existsResults.actualDiskReads) *
                            100
                        ).toFixed(2) + "%",
                    speedup: (existsResults.executionTimeMs / cacheResults.executionTimeMs).toFixed(2) + "x",
                },
            },
        };
    }

    /**
     * 실제 디스크 I/O 읽기 횟수 조회 (Innodb_buffer_pool_reads)
     * 버퍼풀에서 만족할 수 없어 디스크에서 읽어야 한 요청 수
     */
    async getAllTests() {
        return await this.prisma.test.findMany();
    }

    private async getActualDiskReads(): Promise<number> {
        try {
            const result = await this.prisma.$queryRaw<
                Array<{ Variable_name: string; Value: string }>
            >`SHOW GLOBAL STATUS LIKE 'Innodb_buffer_pool_reads'`;

            if (Array.isArray(result) && result.length > 0) {
                return parseInt(result[0].Value, 10) || 0;
            }
        } catch (err) {
            return 0;
        }

        return 0;
    }
}
