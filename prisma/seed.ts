import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

async function main() {
  console.log('Starting database seed...');

  // Clear existing data
  await prisma.mapCourseLectureAsset.deleteMany({});
  await prisma.assets.deleteMany({});
  await prisma.courseLectures.deleteMany({});

  // Create Assets: 60 total (10 VIDEO + 50 DOCUMENT)
  const videoUrls = [
    'https://example.com/videos/lecture_1.mp4',
    'https://example.com/videos/lecture_2.mp4',
    'https://example.com/videos/lecture_3.mp4',
    'https://example.com/videos/lecture_4.mp4',
    'https://example.com/videos/lecture_5.mp4',
    'https://example.com/videos/lecture_6.mp4',
    'https://example.com/videos/lecture_7.mp4',
    'https://example.com/videos/lecture_8.mp4',
    'https://example.com/videos/lecture_9.mp4',
    'https://example.com/videos/lecture_10.mp4',
  ];

  const documentUrls = Array.from({ length: 50 }, (_, i) => ({
    lectureNum: Math.floor(i / 5) + 1,
    docNum: (i % 5) + 1,
  })).map(
    (item) =>
      `https://example.com/docs/lecture_${item.lectureNum}_doc_${item.docNum}.pdf`,
  );

  // Create video assets
  const videoAssets = await Promise.all(
    videoUrls.map((url) =>
      prisma.assets.create({
        data: {
          url,
          type: 1, // VIDEO
        },
      }),
    ),
  );

  console.log(`✓ Created ${videoAssets.length} video assets`);

  // Create document assets
  const documentAssets = await Promise.all(
    documentUrls.map((url) =>
      prisma.assets.create({
        data: {
          url,
          type: 2, // DOCUMENT
        },
      }),
    ),
  );

  console.log(`✓ Created ${documentAssets.length} document assets`);

  // Create CourseLectures: 10 total
  const lectures = await Promise.all(
    Array.from({ length: 10 }, (_, i) => i + 1).map((lectureNum) =>
      prisma.courseLectures.create({
        data: {
          courseId: 1,
          sequence: lectureNum,
          title: `Lecture ${lectureNum}: ${['Introduction', 'Basics', 'Advanced', 'Practice', 'Summary', 'Review', 'Deep Dive', 'Projects', 'Best Practices', 'Conclusion'][lectureNum - 1]}`,
          isVideoAsset: true,
          isDocumentAsset: true,
        },
      }),
    ),
  );

  console.log(`✓ Created ${lectures.length} course lectures`);

  // Create mappings: each lecture has 1 video + 5 documents = 6 assets per lecture
  const mappings = [];

  for (let lectureIndex = 0; lectureIndex < 10; lectureIndex++) {
    const lectureId = lectures[lectureIndex].id;

    // Add video (one per lecture)
    mappings.push(
      prisma.mapCourseLectureAsset.create({
        data: {
          courseLectureId: lectureId,
          assetId: videoAssets[lectureIndex].id,
        },
      }),
    );

    // Add 5 documents (5 per lecture)
    for (let docIndex = 0; docIndex < 5; docIndex++) {
      const assetIndex = lectureIndex * 5 + docIndex;
      mappings.push(
        prisma.mapCourseLectureAsset.create({
          data: {
            courseLectureId: lectureId,
            assetId: documentAssets[assetIndex].id,
          },
        }),
      );
    }
  }

  await Promise.all(mappings);
  console.log(`✓ Created ${mappings.length} mappings`);

  console.log('✓ Database seed completed successfully!');
}

main()
  .then(async () => {
    await prisma.$disconnect();
  })
  .catch(async (e) => {
    console.error(e);
    await prisma.$disconnect();
    process.exit(1);
  });
