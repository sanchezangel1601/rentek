import { Body, Controller, Post, UseGuards } from '@nestjs/common';
import { IsString, MaxLength, MinLength } from 'class-validator';
import { InternalKeyGuard } from '../common/internal-key.guard.js';
import { AdvisorService } from './advisor.service.js';

class AdvisorRequestDto {
  @IsString()
  @MinLength(10)
  @MaxLength(4000)
  question!: string;
}

@Controller('internal/advisor')
@UseGuards(InternalKeyGuard)
export class AdvisorController {
  constructor(private readonly advisor: AdvisorService) {}

  @Post()
  advise(@Body() body: AdvisorRequestDto) {
    return this.advisor.advise(body.question);
  }
}
