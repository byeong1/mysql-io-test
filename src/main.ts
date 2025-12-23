import { NestFactory } from "@nestjs/core";
import { AppModule } from "./app.module";

async function bootstrap() {
    const app = await NestFactory.create(AppModule);

    const port = 3100;

    await app.listen(port);
    console.log(`✓ Application is running on: http://localhost:${port}`);
    console.log(`✓ API Documentation:`);
    console.log(`  - Health Check: http://localhost:${port}/health`);
    console.log(`  - Compare All Methods: http://localhost:${port}/io-measurement/compare`);
}

bootstrap();
