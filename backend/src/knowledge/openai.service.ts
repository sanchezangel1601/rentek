import { Injectable, ServiceUnavailableException } from '@nestjs/common';

@Injectable()
export class OpenAiService {
  async createEmbedding(input: string): Promise<number[]> {
    const response = await this.request('/embeddings', {
      model: process.env.OPENAI_EMBEDDING_MODEL ?? 'text-embedding-3-small',
      input,
      dimensions: 1536,
    });
    const data = response as { data?: Array<{ embedding?: number[] }> };
    const embedding = data.data?.[0]?.embedding;
    if (!embedding || embedding.length !== 1536) {
      throw new Error('OpenAI returned an invalid embedding');
    }
    return embedding;
  }

  async answer(question: string, context: string): Promise<string> {
    const response = await this.request('/chat/completions', {
      model: process.env.OPENAI_CHAT_MODEL ?? 'gpt-4o-mini',
      temperature: 0.2,
      messages: [
        {
          role: 'system',
          content:
            'Eres un asesor técnico de renta de maquinaria. Responde en español, ' +
            'usa únicamente el contexto y el catálogo proporcionados, indica cuando ' +
            'faltan datos y no inventes disponibilidad, precios ni especificaciones. ' +
            'Sugiere verificar los límites operativos con el fabricante.',
        },
        { role: 'user', content: `Consulta: ${question}\n\nContexto:\n${context}` },
      ],
    });
    const data = response as {
      choices?: Array<{ message?: { content?: string } }>;
    };
    const answer = data.choices?.[0]?.message?.content;
    if (!answer) throw new Error('OpenAI returned an empty answer');
    return answer;
  }

  private async request(path: string, body: Record<string, unknown>): Promise<unknown> {
    const apiKey = process.env.OPENAI_API_KEY;
    if (!apiKey) {
      throw new ServiceUnavailableException('OPENAI_API_KEY is not configured');
    }
    const response = await fetch(`https://api.openai.com/v1${path}`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(30_000),
    });
    if (!response.ok) {
      throw new Error(`OpenAI returned HTTP ${response.status}`);
    }
    return response.json();
  }
}
