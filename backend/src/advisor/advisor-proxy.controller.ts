import {
  Body,
  Controller,
  GatewayTimeoutException,
  Post,
  ServiceUnavailableException,
} from '@nestjs/common';
import { IsString, MaxLength, MinLength } from 'class-validator';

class AdvisorQuestionDto {
  @IsString()
  @MinLength(10)
  @MaxLength(4000)
  question!: string;
}

@Controller('advisor')
export class AdvisorProxyController {
  @Post()
  async ask(@Body() body: AdvisorQuestionDto) {
    const webhook = process.env.N8N_ADVISOR_WEBHOOK_URL;
    if (!webhook) {
      throw new ServiceUnavailableException('n8n advisor webhook is not configured');
    }

    let response: Response;
    try {
      response = await fetch(webhook, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(body),
        signal: AbortSignal.timeout(90_000),
      });
    } catch (error) {
      if (error instanceof Error && error.name === 'TimeoutError') {
        throw new GatewayTimeoutException('n8n advisor request timed out');
      }
      throw new ServiceUnavailableException('Unable to reach n8n advisor', {
        cause: error,
      });
    }
    if (!response.ok) {
      throw new ServiceUnavailableException(
        `n8n advisor returned HTTP ${response.status}`,
      );
    }
    return response.json();
  }
}
