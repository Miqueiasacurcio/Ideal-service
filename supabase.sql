create table if not exists public.employees (
  id text primary key,
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null check (length(trim(name)) between 1 and 100),
  rate numeric(12, 2) not null check (rate > 0),
  pix_key text,
  pix_key_type text check (pix_key_type in ('cpf', 'cnpj', 'email', 'phone', 'random')),
  unique (id, owner_id),
  check ((pix_key is null and pix_key_type is null) or (pix_key is not null and pix_key_type is not null))
);

create table if not exists public.attendances (
  id text primary key,
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  employee_id text not null,
  date date not null,
  rate numeric(12, 2) not null check (rate > 0),
  unique (owner_id, employee_id, date),
  foreign key (employee_id, owner_id) references public.employees (id, owner_id) on delete cascade
);

create table if not exists public.advances (
  id text primary key,
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  employee_id text not null,
  date date not null,
  amount numeric(12, 2) not null check (amount > 0),
  note text not null default '',
  foreign key (employee_id, owner_id) references public.employees (id, owner_id) on delete cascade
);

create table if not exists public.weekly_payments (
  id text primary key,
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  employee_id text not null,
  period_start date not null,
  period_end date not null,
  amount numeric(12, 2) not null check (amount > 0),
  paid_at timestamptz not null,
  unique (owner_id, employee_id, period_start, period_end),
  check (period_end >= period_start),
  foreign key (employee_id, owner_id) references public.employees (id, owner_id) on delete cascade
);

alter table public.employees enable row level security;
alter table public.attendances enable row level security;
alter table public.advances enable row level security;
alter table public.weekly_payments enable row level security;

drop policy if exists "Employees are private to their owner" on public.employees;
create policy "Employees are private to their owner" on public.employees
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

drop policy if exists "Attendances are private to their owner" on public.attendances;
create policy "Attendances are private to their owner" on public.attendances
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

drop policy if exists "Advances are private to their owner" on public.advances;
create policy "Advances are private to their owner" on public.advances
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

drop policy if exists "Weekly payments are private to their owner" on public.weekly_payments;
create policy "Weekly payments are private to their owner" on public.weekly_payments
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

grant usage on schema public to authenticated;
grant select, insert, update, delete on public.employees, public.attendances, public.advances, public.weekly_payments to authenticated;

create or replace function public.save_diaria_state(p_state jsonb)
returns void
language plpgsql
security invoker
set search_path = public, pg_temp
as $$
declare
  v_owner uuid := auth.uid();
begin
  if v_owner is null then
    raise exception 'Authentication required';
  end if;

  if jsonb_typeof(p_state -> 'employees') is distinct from 'array'
     or jsonb_typeof(p_state -> 'attendances') is distinct from 'array'
     or jsonb_typeof(p_state -> 'advances') is distinct from 'array'
     or jsonb_typeof(p_state -> 'payments') is distinct from 'array' then
    raise exception 'Invalid state format';
  end if;

  delete from public.weekly_payments where owner_id = v_owner;
  delete from public.advances where owner_id = v_owner;
  delete from public.attendances where owner_id = v_owner;
  delete from public.employees where owner_id = v_owner;

  insert into public.employees (id, owner_id, name, rate, pix_key, pix_key_type)
  select e.id, v_owner, e.name, e.rate, nullif(e.pix_key, ''), nullif(e.pix_key_type, '')
  from jsonb_to_recordset(p_state -> 'employees') as e(
    id text, name text, rate numeric, pix_key text, pix_key_type text
  );

  insert into public.attendances (id, owner_id, employee_id, date, rate)
  select a.id, v_owner, a.employee_id, a.date, a.rate
  from jsonb_to_recordset(p_state -> 'attendances') as a(
    id text, employee_id text, date date, rate numeric
  );

  insert into public.advances (id, owner_id, employee_id, date, amount, note)
  select a.id, v_owner, a.employee_id, a.date, a.amount, coalesce(a.note, '')
  from jsonb_to_recordset(p_state -> 'advances') as a(
    id text, employee_id text, date date, amount numeric, note text
  );

  insert into public.weekly_payments (id, owner_id, employee_id, period_start, period_end, amount, paid_at)
  select p.id, v_owner, p.employee_id, p.period_start, p.period_end, p.amount, p.paid_at
  from jsonb_to_recordset(p_state -> 'payments') as p(
    id text, employee_id text, period_start date, period_end date, amount numeric, paid_at timestamptz
  );
end;
$$;

grant execute on function public.save_diaria_state(jsonb) to authenticated;
