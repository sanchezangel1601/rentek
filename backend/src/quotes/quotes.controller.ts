import { Body, Controller, Post } from '@nestjs/common';
import { CreateCustomerDto, CreateQuoteDto } from './quote.dto.js';
import { QuotesService } from './quotes.service.js';

@Controller()
export class QuotesController {
  constructor(private readonly quotes: QuotesService) {}

  @Post('customers')
  createCustomer(@Body() body: CreateCustomerDto) {
    return this.quotes.createCustomer(body);
  }

  @Post('quotes')
  createQuote(@Body() body: CreateQuoteDto) {
    return this.quotes.createQuote(body);
  }
}
