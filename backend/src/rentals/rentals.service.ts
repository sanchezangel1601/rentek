import {
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { DatabaseService } from '../database/database.service.js';

@Injectable()
export class RentalsService {
  constructor(private readonly database: DatabaseService) {}

  async confirmQuote(quoteId: string) {
    const client = await this.database.connect();
    try {
      await client.query('BEGIN');
      const quote = await client.query(
        `SELECT * FROM quotes
          WHERE id = $1
          FOR UPDATE`,
        [quoteId],
      );
      if (!quote.rowCount) throw new NotFoundException('Quote not found');
      const row = quote.rows[0];
      if (row.status !== 'pending' || new Date(row.expires_at) <= new Date()) {
        throw new ConflictException('Quote is no longer valid');
      }

      const rental = await client.query(
        `INSERT INTO rentals
           (quote_id, machine_id, customer_id, start_date, end_date, status,
            destination_address, total_amount)
         VALUES ($1, $2, $3, $4, $5, 'reserved', $6, $7)
         RETURNING *`,
        [
          row.id,
          row.machine_id,
          row.customer_id,
          row.start_date,
          row.end_date,
          row.destination_address,
          row.total_amount,
        ],
      );
      const delivery = await client.query(
        `INSERT INTO deliveries
           (rental_id, direction, address, distance_meters,
            duration_seconds, freight_amount)
         VALUES ($1, 'delivery', $2, $3, $4, $5)
         RETURNING *`,
        [
          rental.rows[0].id,
          row.destination_address,
          row.route_distance_meters,
          row.route_duration_seconds,
          row.freight_amount,
        ],
      );
      await client.query(
        `UPDATE quotes SET status = 'accepted' WHERE id = $1`,
        [row.id],
      );
      await client.query('COMMIT');
      return { ...rental.rows[0], delivery: delivery.rows[0] };
    } catch (error) {
      await client.query('ROLLBACK');
      if (
        typeof error === 'object' &&
        error !== null &&
        'code' in error &&
        error.code === '23P01'
      ) {
        throw new ConflictException('Machine is no longer available for those dates');
      }
      throw error;
    } finally {
      client.release();
    }
  }
}
