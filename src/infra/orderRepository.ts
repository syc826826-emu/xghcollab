import type { Order } from '../domain/order.js';

export interface OrderRepository {
  save(order: Order): void;
  findById(id: string): Order | undefined;
  all(): Order[];
}
