-- ShopStock — Admin extras (plan sections 9, 13, 15; Demo 2 / Phase 7)
-- Adds the default low-stock level setting and set_employee_active.
-- Categories, payment methods and shop_settings already have admin-only
-- RLS policies + grants from 0002_rls.sql.

alter table shop_settings
  add column default_low_stock integer not null default 2
  check (default_low_stock >= 0);

-- Usernames live on the profile so the Team screen can show them and reset
-- passwords through the manage-employee Edge Function.
alter table profiles add column username text;
update profiles p
   set username = lower(split_part(u.email, '@', 1))
  from auth.users u
 where u.id = p.id and p.username is null;
create unique index profiles_username_idx on profiles (lower(username))
  where username is not null;

-- Team changes update the open Team screen live
alter publication supabase_realtime add table profiles;

-- ---------------------------------------------------------------------------
-- set_employee_active — turn an employee's access on/off (admin only)
-- A turned-off employee keeps their login but is_staff()/is_admin() are false,
-- so every read and RPC is refused.
-- ---------------------------------------------------------------------------
create or replace function set_employee_active(p_employee_id uuid, p_active boolean)
returns void
language plpgsql security definer set search_path = public as $$
declare
  v_target profiles%rowtype;
begin
  if not is_admin() then raise exception 'not allowed'; end if;

  select * into v_target from profiles where id = p_employee_id for update;
  if not found then raise exception 'Employee not found.'; end if;
  if v_target.role = 'admin' then
    raise exception 'You cannot turn off an owner account.';
  end if;

  update profiles set active = coalesce(p_active, false) where id = p_employee_id;
end $$;

revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated, service_role;
