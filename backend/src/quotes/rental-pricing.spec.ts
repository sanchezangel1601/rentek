import { calculateRentalPrice } from './rental-pricing.js';

describe('calculateRentalPrice', () => {
  const rates = [
    { period: 'day' as const, amount: 100 },
    { period: 'week' as const, amount: 600 },
    { period: 'month' as const, amount: 2000 },
  ];

  it('uses the cheapest weekly and daily combination', () => {
    expect(calculateRentalPrice(8, rates)).toBe(700);
  });

  it('uses monthly rates for a full month', () => {
    expect(calculateRentalPrice(30, rates)).toBe(2000);
  });

  it('rejects invalid rental durations and missing daily prices', () => {
    expect(() => calculateRentalPrice(0, rates)).toThrow(RangeError);
    expect(() => calculateRentalPrice(2, [{ period: 'week', amount: 600 }])).toThrow(
      'Machine is missing a valid daily rental rate',
    );
  });
});
