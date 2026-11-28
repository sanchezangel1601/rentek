export interface RentalRate {
  period: 'day' | 'week' | 'month';
  amount: number | string;
}

export function calculateRentalPrice(days: number, rates: RentalRate[]): number {
  if (!Number.isInteger(days) || days < 1) {
    throw new RangeError('Rental duration must be a positive number of days');
  }

  const costs = new Map(rates.map((rate) => [rate.period, Number(rate.amount)]));
  const dailyRate = costs.get('day');
  if (dailyRate === undefined || !Number.isFinite(dailyRate) || dailyRate < 0) {
    throw new Error('Machine is missing a valid daily rental rate');
  }

  const best = Array<number>(days + 1).fill(Number.POSITIVE_INFINITY);
  best[0] = 0;
  for (let totalDays = 1; totalDays <= days; totalDays += 1) {
    best[totalDays] = best[totalDays - 1] + dailyRate;
    const weeklyRate = costs.get('week');
    if (totalDays >= 7 && weeklyRate !== undefined) {
      best[totalDays] = Math.min(best[totalDays], best[totalDays - 7] + weeklyRate);
    }
    const monthlyRate = costs.get('month');
    if (totalDays >= 30 && monthlyRate !== undefined) {
      best[totalDays] = Math.min(best[totalDays], best[totalDays - 30] + monthlyRate);
    }
  }
  return Math.round(best[days] * 100) / 100;
}
