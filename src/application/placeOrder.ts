import { createOrder, type Order, type OrderLine } from '../domain/order.js';
import { priceOrder, type PriceBreakdown } from '../domain/pricing.js';
import type { OrderRepository } from '../infra/orderRepository.js';

export interface PlaceOrderCommand {
  id: string;
  customerId: string;
  region: string;
  lines: OrderLine[];
  discountCode?: string;
}

export interface PlaceOrderResult {
  order: Order;
  pricing: PriceBreakdown;
}

export function placeOrder(
  cmd: PlaceOrderCommand,
  repo: OrderRepository,
  now: Date = new Date(),
): PlaceOrderResult {
  const order = createOrder(cmd.id, cmd.customerId, cmd.region, cmd.lines, now);
  const pricing = priceOrder(order.lines, order.region, cmd.discountCode);
  repo.save(order);
  return { order, pricing };
}
