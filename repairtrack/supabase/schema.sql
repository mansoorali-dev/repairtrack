-- RepairTrack backend. Paste this whole file into Supabase -> SQL Editor -> Run.

create table if not exists customers (
  id uuid primary key,
  name text not null,
  phone text not null
);

create table if not exists jobs (
  id uuid primary key,
  customer_id uuid not null references customers(id),
  device_model text not null,
  fault text not null,
  estimate numeric not null default 0,
  approved boolean not null default false,
  status text not null default 'received',
  technician text,
  tracking_code text not null unique,
  photo_url text,
  version int not null default 1,
  archived boolean not null default false,
  edited_by text,
  created_at timestamptz not null,
  updated_at timestamptz not null
);

create table if not exists status_history (
  id uuid primary key,
  job_id uuid not null references jobs(id),
  status text not null,
  changed_at timestamptz not null
);

create table if not exists payments (
  id uuid primary key,
  job_id uuid not null references jobs(id),
  amount numeric not null,
  created_at timestamptz not null
);

-- Row-level security: only signed-in staff can touch the tables directly.
alter table customers enable row level security;
alter table jobs enable row level security;
alter table status_history enable row level security;
alter table payments enable row level security;

create policy "staff all" on customers for all to authenticated using (true) with check (true);
create policy "staff all" on jobs for all to authenticated using (true) with check (true);
create policy "staff all" on status_history for all to authenticated using (true) with check (true);
create policy "staff all" on payments for all to authenticated using (true) with check (true);

-- Customer tracking: anonymous users can ONLY call these two functions,
-- and only with a valid tracking code.
create or replace function track_job(code text)
returns table (customer_name text, device_model text, status text, estimate numeric,
               approved boolean, paid numeric, updated_at timestamptz)
language sql security definer set search_path = public as $$
  select c.name, j.device_model, j.status, j.estimate, j.approved,
         coalesce((select sum(p.amount) from payments p where p.job_id = j.id), 0),
         j.updated_at
  from jobs j join customers c on c.id = j.customer_id
  where j.tracking_code = upper(code) and j.archived = false;
$$;

create or replace function approve_estimate(code text)
returns boolean
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  update jobs
     set approved = true, version = version + 1, edited_by = 'customer', updated_at = now()
   where tracking_code = upper(code) and archived = false
     and approved = false and estimate > 0;
  get diagnostics n = row_count;
  return n > 0;
end;
$$;

grant execute on function track_job(text) to anon, authenticated;
grant execute on function approve_estimate(text) to anon, authenticated;

-- Photo storage bucket
insert into storage.buckets (id, name, public) values ('job-photos', 'job-photos', true)
on conflict (id) do nothing;

create policy "staff photo insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'job-photos');
create policy "staff photo update" on storage.objects for update to authenticated
  using (bucket_id = 'job-photos');
create policy "staff photo select" on storage.objects for select to authenticated
  using (bucket_id = 'job-photos');
