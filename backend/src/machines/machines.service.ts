import { Injectable } from '@nestjs/common';
import { DatabaseService } from '../database/database.service.js';

@Injectable()
export class MachinesService {
  constructor(private readonly database: DatabaseService) {}

  list(filters: { q?: string; category?: string }) {
    return this.database.query(
      `SELECT m.*,
              COALESCE(
                jsonb_agg(jsonb_build_object('period', r.period, 'amount', r.amount)
                          ORDER BY r.period) FILTER (WHERE r.id IS NOT NULL),
                '[]'::jsonb
              ) AS rates
         FROM machines m
         LEFT JOIN machine_rates r ON r.machine_id = m.id
        WHERE m.status = 'available'
          AND ($1::text IS NULL OR
               concat_ws(' ', m.name, m.brand, m.model, m.category, m.description)
                 ILIKE '%' || $1 || '%')
          AND ($2::text IS NULL OR m.category = $2)
        GROUP BY m.id
        ORDER BY m.category, m.name`,
      [filters.q ?? null, filters.category ?? null],
    ).then((result) => result.rows);
  }

  async get(id: string) {
    const result = await this.database.query(
      `SELECT m.*,
              COALESCE(
                jsonb_agg(jsonb_build_object('period', r.period, 'amount', r.amount)
                          ORDER BY r.period) FILTER (WHERE r.id IS NOT NULL),
                '[]'::jsonb
              ) AS rates
         FROM machines m
         LEFT JOIN machine_rates r ON r.machine_id = m.id
        WHERE m.id::text = $1 OR m.code = $1
        GROUP BY m.id`,
      [id],
    );
    return result.rows[0] ?? null;
  }

  async availability(id: string, startDate: string, endDate: string) {
    const result = await this.database.query(
      `SELECT m.id, m.code,
              m.status = 'available'
              AND NOT EXISTS (
                SELECT 1 FROM rentals r
                 WHERE r.machine_id = m.id
                   AND r.status IN ('reserved', 'confirmed', 'active')
                   AND daterange(r.start_date, r.end_date, '[)') &&
                       daterange($2::date, $3::date, '[)')
              )
              AND NOT EXISTS (
                SELECT 1 FROM maintenance_windows w
                 WHERE w.machine_id = m.id
                   AND w.during && daterange($2::date, $3::date, '[)')
              ) AS available
         FROM machines m
        WHERE m.id::text = $1 OR m.code = $1`,
      [id, startDate, endDate],
    );
    return result.rows[0] ?? null;
  }
}
