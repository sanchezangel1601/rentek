import { Module } from '@nestjs/common';
import { AdvisorProxyController } from './advisor/advisor-proxy.controller.js';
import { InternalKeyGuard } from './common/internal-key.guard.js';
import { DatabaseModule } from './database/database.module.js';
import { HealthController } from './health.controller.js';
import { AdvisorController } from './knowledge/advisor.controller.js';
import { AdvisorService } from './knowledge/advisor.service.js';
import { KnowledgeController } from './knowledge/knowledge.controller.js';
import { OpenAiService } from './knowledge/openai.service.js';
import { MachinesController } from './machines/machines.controller.js';
import { MachinesService } from './machines/machines.service.js';
import { QuotesController } from './quotes/quotes.controller.js';
import { QuotesService } from './quotes/quotes.service.js';
import { RentalsController } from './rentals/rentals.controller.js';
import { RentalsService } from './rentals/rentals.service.js';
import { GoogleMapsService } from './services/google-maps.service.js';

@Module({
  imports: [DatabaseModule],
  controllers: [
    HealthController,
    MachinesController,
    QuotesController,
    RentalsController,
    KnowledgeController,
    AdvisorController,
    AdvisorProxyController,
  ],
  providers: [
    MachinesService,
    QuotesService,
    RentalsService,
    GoogleMapsService,
    OpenAiService,
    AdvisorService,
    InternalKeyGuard,
  ],
})
export class AppModule {}
