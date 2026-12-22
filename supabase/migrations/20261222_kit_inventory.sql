-- =====================================================================
-- Sexey's Music kit: inventory, venues and gig kit lists (kit.html)
-- =====================================================================
-- STAFF ONLY. Every table has row level security with a single rule:
-- the signed-in person's profile must have role = 'staff'. Pupils get no
-- rows and cannot write; people who are not logged in have no access at all.
--
-- Only ADDS new things (all named kit_...). Nothing belonging to the
-- booking site is changed.
--
-- HOW TO RUN: Supabase dashboard -> SQL Editor -> paste all -> Run. Once.
-- It is one transaction: if any step errors, nothing is changed.
-- =====================================================================
begin;

create function public.kit_is_staff()
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'staff');
$$;
revoke all on function public.kit_is_staff() from public, anon;
grant execute on function public.kit_is_staff() to authenticated;

-- ---------------------------------------------------------------------
-- Kinds of kit ("Vocal microphone"). Inventory, set-ups and venues all
-- point at these, which is how a kit list matches need against stock.
-- ---------------------------------------------------------------------
create table public.kit_types (
  id bigint generated always as identity primary key,
  name text not null check (btrim(name) <> ''),
  category text not null default 'Other' check (btrim(category) <> '')
);
create unique index kit_types_name on public.kit_types (lower(name));

-- What we own. One row per thing, or per batch of identical things.
create table public.kit_items (
  id bigint generated always as identity primary key,
  type_id bigint not null references public.kit_types,
  name text,                       -- make / model
  tag text,                        -- label or asset number
  serial text,
  quantity int not null default 1 check (quantity >= 1),
  unusable int not null default 0, -- how many of a batch can't be used
  condition text not null default 'good' check (condition in ('good','worn','repair','missing')),
  fault text,
  location text,
  loaned_to text,                  -- filled in = not available for gigs
  notes text,
  updated_at timestamptz not null default now(),
  constraint kit_items_unusable check (unusable between 0 and quantity)
);
create unique index kit_items_tag on public.kit_items (lower(tag));
create index kit_items_type on public.kit_items (type_id);

-- Condition history, written by the trigger below and never edited
create table public.kit_item_log (
  id bigint generated always as identity primary key,
  item_id bigint not null references public.kit_items on delete cascade,
  at timestamptz not null default now(),
  by_name text,
  condition text not null,
  unusable int not null,
  fault text
);
create index kit_item_log_item on public.kit_item_log (item_id);

-- Players, ensembles and tech rigs, and what each one needs
create table public.kit_setups (
  id bigint generated always as identity primary key,
  name text not null check (btrim(name) <> ''),
  kind text not null check (kind in ('player','ensemble','rig')),
  notes text
);
create unique index kit_setups_name on public.kit_setups (lower(name));
create table public.kit_setup_lines (
  setup_id bigint not null references public.kit_setups on delete cascade,
  type_id bigint not null references public.kit_types,
  qty int not null check (qty >= 1),
  primary key (setup_id, type_id)
);
create table public.kit_setup_parts (    -- ensemble = so many of each player
  setup_id bigint not null references public.kit_setups on delete cascade,
  part_id bigint not null references public.kit_setups,
  qty int not null check (qty >= 1),
  primary key (setup_id, part_id),
  check (setup_id <> part_id)
);

create table public.kit_venues (
  id bigint generated always as identity primary key,
  name text not null check (btrim(name) <> ''),
  address text,
  contact text,
  notes text
);
create unique index kit_venues_name on public.kit_venues (lower(name));
create table public.kit_venue_lines (
  venue_id bigint not null references public.kit_venues on delete cascade,
  type_id bigint not null references public.kit_types,
  qty int not null check (qty >= 1),
  primary key (venue_id, type_id)
);

create table public.kit_gigs (
  id bigint generated always as identity primary key,
  name text not null check (btrim(name) <> ''),
  gig_date date not null,
  venue_id bigint references public.kit_venues,
  turns boolean not null default false,  -- true: acts play in turn and share kit
  notes text
);
create table public.kit_gig_setups (
  gig_id bigint not null references public.kit_gigs on delete cascade,
  setup_id bigint not null references public.kit_setups,
  qty int not null check (qty >= 1),
  primary key (gig_id, setup_id)
);
-- Per-gig changes to one line of the kit list, and its packing ticks
create table public.kit_gig_lines (
  gig_id bigint not null references public.kit_gigs on delete cascade,
  type_id bigint not null references public.kit_types,
  extra int not null default 0,          -- more (or fewer) than worked out
  own boolean not null default false,    -- bring ours even if the venue has it
  packed int not null default 0 check (packed >= 0),  -- how many were packed
  returned boolean not null default false,
  primary key (gig_id, type_id)
);

-- ---------------------------------------------------------------------
-- Condition history
-- ---------------------------------------------------------------------
create function public.kit_log_condition()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' and (new.condition, new.unusable, new.fault)
       is not distinct from (old.condition, old.unusable, old.fault) then
    return null;
  end if;
  insert into public.kit_item_log (item_id, by_name, condition, unusable, fault)
  values (new.id, (select full_name from public.profiles where id = auth.uid()),
          new.condition, new.unusable, new.fault);
  return null;
end $$;
revoke all on function public.kit_log_condition() from public, anon, authenticated;
create trigger kit_log_condition after insert or update on public.kit_items
  for each row execute function public.kit_log_condition();

create function public.kit_touch()
returns trigger language plpgsql set search_path = '' as $$
begin new.updated_at := now(); return new; end $$;
revoke all on function public.kit_touch() from public, anon, authenticated;
create trigger kit_touch before update on public.kit_items
  for each row execute function public.kit_touch();

-- ---------------------------------------------------------------------
-- Staff only, on every table
-- ---------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['kit_types','kit_items','kit_item_log','kit_setups','kit_setup_lines',
    'kit_setup_parts','kit_venues','kit_venue_lines','kit_gigs','kit_gig_setups','kit_gig_lines'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    if t = 'kit_item_log' then
      execute format('grant select on public.%I to authenticated', t);
      execute format('create policy "kit: staff read" on public.%I for select to authenticated
        using ((select public.kit_is_staff()))', t);
    else
      execute format('grant select, insert, update, delete on public.%I to authenticated', t);
      execute format('create policy "kit: staff only" on public.%I for all to authenticated
        using ((select public.kit_is_staff())) with check ((select public.kit_is_staff()))', t);
    end if;
  end loop;
end $$;

-- ---------------------------------------------------------------------
-- Starter kinds and set-ups. All editable or deletable in the app.
-- No equipment, venues or gigs are made up.
-- ---------------------------------------------------------------------
insert into public.kit_types (name, category) values
  ('Vocal microphone','Microphones'),('Instrument microphone','Microphones'),('Drum microphone set','Microphones'),
  ('Microphone stand','Stands'),('Music stand','Stands'),('Guitar stand','Stands'),('Keyboard stand','Stands'),('Speaker stand','Stands'),
  ('XLR cable','Cables and power'),('Instrument lead','Cables and power'),('Extension lead','Cables and power'),('DI box','Cables and power'),
  ('PA speaker','Sound'),('Stage monitor','Sound'),('Mixing desk','Sound'),
  ('Electric guitar','Guitars and amps'),('Acoustic guitar','Guitars and amps'),('Bass guitar','Guitars and amps'),
  ('Guitar amp','Guitars and amps'),('Bass amp','Guitars and amps'),
  ('Stage piano','Keyboards'),('Sustain pedal','Keyboards'),('Keyboard stool','Keyboards'),
  ('Drum kit','Drums and percussion'),('Drum stool','Drums and percussion'),('Cymbal set','Drums and percussion'),('Drum mat','Drums and percussion'),
  ('Chair','Staging');

insert into public.kit_setups (name, kind) values
  ('Singer','player'),('Electric guitarist','player'),('Acoustic guitarist','player'),('Bass guitarist','player'),
  ('Keyboard player','player'),('Drummer','player'),('Seated player with music','player'),
  ('Rock band','ensemble'),('Small PA','rig');

insert into public.kit_setup_lines (setup_id, type_id, qty)
select s.id, t.id, v.qty from (values
  ('Singer','Vocal microphone',1),('Singer','Microphone stand',1),('Singer','XLR cable',1),
  ('Electric guitarist','Electric guitar',1),('Electric guitarist','Guitar amp',1),('Electric guitarist','Instrument lead',1),
  ('Electric guitarist','Guitar stand',1),('Electric guitarist','Extension lead',1),
  ('Acoustic guitarist','Acoustic guitar',1),('Acoustic guitarist','DI box',1),('Acoustic guitarist','Instrument lead',1),
  ('Acoustic guitarist','XLR cable',1),('Acoustic guitarist','Guitar stand',1),
  ('Bass guitarist','Bass guitar',1),('Bass guitarist','Bass amp',1),('Bass guitarist','Instrument lead',1),
  ('Bass guitarist','Guitar stand',1),('Bass guitarist','Extension lead',1),
  ('Keyboard player','Stage piano',1),('Keyboard player','Keyboard stand',1),('Keyboard player','Keyboard stool',1),
  ('Keyboard player','Sustain pedal',1),('Keyboard player','DI box',2),('Keyboard player','Instrument lead',2),
  ('Keyboard player','XLR cable',2),('Keyboard player','Extension lead',1),
  ('Drummer','Drum kit',1),('Drummer','Drum stool',1),('Drummer','Cymbal set',1),('Drummer','Drum mat',1),
  ('Seated player with music','Chair',1),('Seated player with music','Music stand',1),
  ('Small PA','PA speaker',2),('Small PA','Speaker stand',2),('Small PA','Stage monitor',2),('Small PA','Mixing desk',1),
  ('Small PA','XLR cable',4),('Small PA','Extension lead',3)
) v(s, t, qty) join public.kit_setups s on s.name = v.s join public.kit_types t on t.name = v.t;

insert into public.kit_setup_parts (setup_id, part_id, qty)
select b.id, p.id, 1 from public.kit_setups b join public.kit_setups p
  on p.name in ('Singer','Electric guitarist','Bass guitarist','Keyboard player','Drummer')
where b.name = 'Rock band';

commit;
