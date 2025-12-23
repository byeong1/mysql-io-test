import { Module } from '@nestjs/common';
import { IOMeasurementService } from './io-measurement.service';
import { IOMeasurementController } from './io-measurement.controller';
import { PrismaService } from '../prisma/prisma.service';

@Module({
  controllers: [IOMeasurementController],
  providers: [IOMeasurementService, PrismaService],
  exports: [IOMeasurementService],
})
export class IOMeasurementModule {}
