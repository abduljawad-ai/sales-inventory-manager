-- ShopStock V2-4 follow-up — live updates when EMI installment details change.
-- edit_installment and shift_installment_dates only update these two tables,
-- so admin devices subscribe to them to keep due dates and reminder cards fresh.
alter publication supabase_realtime add table installment_plans, installments;
