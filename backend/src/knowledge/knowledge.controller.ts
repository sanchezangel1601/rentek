import {
  BadRequestException,
  Body,
  Controller,
  Post,
  UseGuards,
} from '@nestjs/common';
import { IsArray, IsNumber, IsOptional, IsString, Max, Min, MinLength } from 'class-validator';
import { DatabaseService } from '../database/database.service.js';
import { OpenAiService } from './openai.service.js';
import { InternalKeyGuard } from '../common/internal-key.guard.js';

class KnowledgeSearchDto {
  @IsArray()
  @IsNumber({}, { each: true })
  embedding!: number[];

  @IsOptional()
  @IsNumber()
  @Min(1)
  @Max(10)
  topK = 5;
}

class IngestKnowledgeDto {
  @IsString()
  @MinLength(2)
  source!: string;

  @IsString()
  @MinLength(2)
  title!: string;

  @IsString()
  @MinLength(20)
  content!: string;
}

@Controller('internal/knowledge')
@UseGuards(InternalKeyGuard)
export class KnowledgeController {
  constructor(
    private readonly database: DatabaseService,
    private readonly openAi: OpenAiService,
  ) {}

  @Post('search')
  async search(@Body() body: KnowledgeSearchDto) {
    if (body.embedding.length !== 1536) {
      throw new BadRequestException('Embedding must contain 1536 dimensions');
    }
    const vector = `[${body.embedding.join(',')}]`;
    const result = await this.database.query(
      `SELECT id, source, title, content,
              1 - (embedding <=> $1::vector) AS similarity
         FROM knowledge_chunks
        WHERE embedding IS NOT NULL
        ORDER BY embedding <=> $1::vector
        LIMIT $2`,
      [vector, body.topK ?? 5],
    );
    return { results: result.rows };
  }

  @Post('ingest')
  async ingest(@Body() body: IngestKnowledgeDto) {
    const embedding = await this.openAi.createEmbedding(body.content);
    const result = await this.database.query(
      `INSERT INTO knowledge_chunks (source, title, content, embedding)
       VALUES ($1, $2, $3, $4::vector)
       RETURNING id, source, title, created_at`,
      [body.source, body.title, body.content, `[${embedding.join(',')}]`],
    );
    return result.rows[0];
  }
}
