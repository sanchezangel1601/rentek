import { Injectable } from '@nestjs/common';
import { DatabaseService } from '../database/database.service.js';
import { OpenAiService } from './openai.service.js';

@Injectable()
export class AdvisorService {
  constructor(
    private readonly database: DatabaseService,
    private readonly openAi: OpenAiService,
  ) {}

  async advise(question: string) {
    const embedding = await this.openAi.createEmbedding(question);
    const contextResult = await this.database.query(
      `SELECT title, content, source,
              1 - (embedding <=> $1::vector) AS similarity
         FROM knowledge_chunks
        WHERE embedding IS NOT NULL
        ORDER BY embedding <=> $1::vector
        LIMIT 5`,
      [`[${embedding.join(',')}]`],
    );
    const machineResult = await this.database.query(
      `SELECT m.code, m.name, m.category, m.description, m.specifications,
              COALESCE(
                jsonb_agg(jsonb_build_object('period', r.period,
                                             'amount', r.amount,
                                             'currency', r.currency))
                  FILTER (WHERE r.id IS NOT NULL),
                '[]'::jsonb
              ) AS rates
         FROM machines m
         LEFT JOIN machine_rates r ON r.machine_id = m.id
        WHERE m.status = 'available'
        GROUP BY m.id
        ORDER BY m.category, m.name`,
    );
    const context = [
      `Manuales y criterios técnicos:\n${JSON.stringify(contextResult.rows)}`,
      `Catálogo disponible ahora (precios solo indicativos; confirmar cotización):\n${JSON.stringify(machineResult.rows)}`,
    ].join('\n\n');
    const answer = await this.openAi.answer(question, context);
    return {
      answer,
      sources: contextResult.rows.map((row) => ({
        title: row.title,
        source: row.source,
        similarity: row.similarity,
      })),
      catalog: machineResult.rows,
    };
  }
}
