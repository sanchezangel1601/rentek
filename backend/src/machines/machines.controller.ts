import {
  Controller,
  BadRequestException,
  Get,
  NotFoundException,
  Param,
  Query,
} from '@nestjs/common';
import { IsDateString, IsOptional, IsString, MinLength } from 'class-validator';
import { MachinesService } from './machines.service.js';

class MachineSearchQuery {
  @IsOptional()
  @IsString()
  @MinLength(1)
  q?: string;

  @IsOptional()
  @IsString()
  category?: string;
}

class AvailabilityQuery {
  @IsDateString()
  startDate!: string;

  @IsDateString()
  endDate!: string;
}

@Controller('machines')
export class MachinesController {
  constructor(private readonly machines: MachinesService) {}

  @Get()
  list(@Query() query: MachineSearchQuery) {
    return this.machines.list(query);
  }

  @Get(':id/availability')
  async availability(
    @Param('id') id: string,
    @Query() query: AvailabilityQuery,
  ) {
    if (new Date(query.endDate) <= new Date(query.startDate)) {
      throw new BadRequestException('endDate must be later than startDate');
    }
    return this.machines.availability(id, query.startDate, query.endDate);
  }

  @Get(':id')
  async get(@Param('id') id: string) {
    const machine = await this.machines.get(id);
    if (!machine) throw new NotFoundException('Machine not found');
    return machine;
  }
}
