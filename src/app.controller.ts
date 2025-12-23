import { Controller, Get } from '@nestjs/common';
import { AppService } from './app.service';

@Controller()
export class AppController {
  constructor(private readonly appService: AppService) {}

  @Get()
  getHello(): string {
    return this.appService.getHello();
  }

  @Get('health')
  getHealth() {
    return {
      status: 'ok',
      message: 'MySQL I/O Measurement Server is running',
      endpoints: {
        singleMeasurement: {
          join: 'GET /io-measurement/join?lectureId=1&iterations=100',
          exists: 'GET /io-measurement/exists?lectureId=1&iterations=100',
          cache: 'GET /io-measurement/cache?lectureId=1&iterations=100',
        },
        comparison: 'GET /io-measurement/compare?lectureId=1&iterations=100',
      },
    };
  }
}
