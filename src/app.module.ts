import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { AppController } from './app.controller';
import { AppService } from './app.service';
import { IOMeasurementModule } from './io-measurement/io-measurement.module';

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      envFilePath: '.env',
    }),
    IOMeasurementModule,
  ],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}
