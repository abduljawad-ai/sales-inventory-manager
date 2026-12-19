-- ShopStock — Top buyers for the New Sale customer picker (V2 follow-up)
-- Returns the most frequent buyers (non-voided sales) so the sale popup can
-- show a short vertical list of repeat customers.
--
-- Security: staff only. Employees only ever see id/name/phone (same boundary
-- as customer_picker()) and only their OWN sales' counts — never balances,
-- history, or other employees' figures. Admins see the full ranking.
-- Returns 0 rows for a turned-off account because is_staff() is false.

create or replace function top_buyers(
  p_days  integer default 90,
  p_limit integer default 5
) returns table(customer_id uuid, name text, phone text, sale_count bigint)
language plpgsql stable security definer set search_path = public as $$
declare
  v_days integer := coalesce(p_days, 90);
  v_limit integer := greatest(coalesce(p_limit, 5), 0);
  v_from timestamptz;
begin
  if not is_staff() then raise exception 'not allowed'; end if;

  if v_days > 0 then
    v_from := now() - make_interval(days => v_days);
  end if;

  if is_admin() then
    return query
      select c.id, c.name, c.phone, count(s.id)::bigint
        from customers c
        join sales s on s.customer_id = c.id and not s.voided
         and (v_from is null or s.created_at >= v_from)
       group by c.id, c.name, c.phone
       order by count(s.id) desc, c.name asc, c.id asc
       limit v_limit;
  else
    return query
      select c.id, c.name, c.phone, count(s.id)::bigint
        from customers c
        join sales s on s.customer_id = c.id and not s.voided
         and s.sold_by = auth.uid()
         and (v_from is null or s.created_at >= v_from)
       group by c.id, c.name, c.phone
       order by count(s.id) desc, c.name asc, c.id asc
       limit v_limit;
  end if;
end $$;

revoke all on function top_buyers(integer, integer) from public, anon, authenticated;
grant execute on function top_buyers(integer, integer) to authenticated;
