import { Body, Controller, Post } from '@nestjs/common';
import { ConfirmQuoteDto } from '../quotes/quote.dto.js';
import { RentalsService } from './rentals.service.js';

@Controller('rentals')
export class RentalsController {
  constructor(private readonly rentals: RentalsService) {}

  @Post()
  confirm(@Body() body: ConfirmQuoteDto) {
    return this.rentals.confirmQuote(body.quoteId);
  }
}
