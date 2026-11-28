import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { DatabaseService } from '../database/database.service.js';
import { GoogleMapsService } from '../services/google-maps.service.js';
import { calculateRentalPrice } from './rental-pricing.js';
import { CreateCustomerDto, CreateQuoteDto } from './quote.dto.js';

@Injectable()
export class QuotesService {
  constructor(
    private readonly database: DatabaseService,
    private readonly maps: GoogleMapsService,
  ) {}

  async createCustomer(customer: CreateCustomerDto) {
    const result = await this.database.query(
      `INSERT INTO customers (name, email, phone, tax_id)
       VALUES ($1, lower($2), $3, $4)
       ON CONFLICT (email) DO UPDATE
         SET name = EXCLUDED.name,
             phone = COALESCE(EXCLUDED.phone, customers.phone),
             tax_id = COALESCE(EXCLUDED.tax_id, customers.tax_id)
       RETURNING id, name, email, phone, tax_id, created_at`,
      [customer.name, customer.email, customer.phone ?? null, customer.taxId ?? null],
    );
    return result.rows[0];
  }

  async createQuote(input: CreateQuoteDto) {
    const start = Date.parse(`${input.startDate.slice(0, 10)}T00:00:00Z`);
    const end = Date.parse(`${input.endDate.slice(0, 10)}T00:00:00Z`);
    const days = Math.ceil((end - start) / 86_400_000);
    if (days < 1 || days > 365) {
      throw new BadRequestException('Rental period must be between 1 and 365 days');
    }

    const machine = await this.database.query(
      `SELECT m.id, m.code, m.status,
              COALESCE(jsonb_agg(jsonb_build_object('period', r.period,
                                                    'amount', r.amount))
                       FILTER (WHERE r.id IS NOT NULL), '[]'::jsonb) AS rates
         FROM machines m
         LEFT JOIN machine_rates r ON r.machine_id = m.id
        WHERE m.id::text = $1 OR m.code = $1
        GROUP BY m.id`,
      [input.machineId],
    );
    if (!machine.rows[0]) throw new NotFoundException('Machine not found');
    if (machine.rows[0].status !== 'available') {
      throw new ConflictException('Machine is not available for rental');
    }

    const overlaps = await this.database.query(
      `SELECT
         EXISTS (SELECT 1 FROM rentals
                  WHERE machine_id = $1
                    AND status IN ('reserved', 'confirmed', 'active')
                    AND daterange(start_date, end_date, '[)') &&
                        daterange($2::date, $3::date, '[)')) OR
         EXISTS (SELECT 1 FROM maintenance_windows
                  WHERE machine_id = $1
                    AND during && daterange($2::date, $3::date, '[)')) AS busy`,
      [machine.rows[0].id, input.startDate, input.endDate],
    );
    if (overlaps.rows[0].busy) {
      throw new ConflictException('Machine is not available for those dates');
    }

    if (input.customerId) {
      const customer = await this.database.query(
        'SELECT 1 FROM customers WHERE id = $1',
        [input.customerId],
      );
      if (!customer.rowCount) throw new NotFoundException('Customer not found');
    }

    const rentAmount = calculateRentalPrice(days, machine.rows[0].rates);
    const route = await this.maps.estimate({
      lat: input.destinationLat,
      lng: input.destinationLng,
    });
    const distanceKm = route.distanceMeters / 1000;
    const freightAmount =
      Math.round(
        distanceKm *
          Number(process.env.FREIGHT_PER_KM ?? 25) *
          2 *
          100,
      ) / 100;
    const operatorAmount = input.withOperator
      ? Math.round(days * Number(process.env.OPERATOR_DAILY_RATE ?? 1500) * 100) /
        100
      : 0;
    const totalAmount =
      Math.round((rentAmount + freightAmount + operatorAmount) * 100) / 100;

    const quote = await this.database.query(
      `INSERT INTO quotes
         (machine_id, customer_id, start_date, end_date, rental_days,
          destination_address, destination_lat, destination_lng, with_operator,
          rent_amount, freight_amount, operator_amount, total_amount,
          route_distance_meters, route_duration_seconds, route_source)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16)
       RETURNING *`,
      [
        machine.rows[0].id,
        input.customerId ?? null,
        input.startDate,
        input.endDate,
        days,
        input.destinationAddress,
        input.destinationLat,
        input.destinationLng,
        input.withOperator,
        rentAmount,
        freightAmount,
        operatorAmount,
        totalAmount,
        route.distanceMeters,
        route.durationSeconds,
        route.source,
      ],
    );
    return { ...quote.rows[0], machine: machine.rows[0] };
  }

}
