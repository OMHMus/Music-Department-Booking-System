-- =====================================================================
-- Sexey's Music kit: repair progress and comments (Repairs in kit.html)
-- =====================================================================
-- STAFF ONLY, like the rest of the kit. Needs 20261222_kit_inventory.sql.
-- Only equipment with something wrong can have a fix status. Once it works
-- again the status clears itself, and the comments stay as a record.
--
-- HOW TO RUN: Supabase dashboard -> SQL Editor -> paste all -> Run. Once.
-- =====================================================================
begin;

-- Empty = nothing has been done yet, or nothing is wrong
alter table public.kit_items add column fix_status text
  check (fix_status in ('looking','parts','away','beyond'));

create table public.kit_fix_notes (
  id bigint generated always as identity primary key,
  item_id bigint not null references public.kit_items on delete cascade,
  at timestamptz not null default now(),
  by_name text,
  status text check (status in ('looking','parts','away','beyond','fixed')),
  comment text
);
create index kit_fix_notes_item on public.kit_fix_notes (item_id);

create function public.kit_is_faulty(p_condition text, p_unusable int)
returns boolean language sql immutable set search_path = '' as $$
  select p_condition in ('worn','repair') or (p_condition = 'good' and p_unusable > 0);
$$;
revoke all on function public.kit_is_faulty(text, int) from public, anon;
grant execute on function public.kit_is_faulty(text, int) to authenticated;

-- Working again (or missing): the fix status no longer applies
create function public.kit_clear_fix_status()
returns trigger language plpgsql set search_path = '' as $$
begin
  if not public.kit_is_faulty(new.condition, new.unusable) then new.fix_status := null; end if;
  return new;
end $$;
revoke all on function public.kit_clear_fix_status() from public, anon, authenticated;
create trigger kit_clear_fix_status before insert or update on public.kit_items
  for each row execute function public.kit_clear_fix_status();

-- Adding a comment signs it, and moves the equipment to that status.
-- "Fixed" puts the equipment back in use in the same step.
create function public.kit_add_fix_note()
returns trigger language plpgsql set search_path = '' as $$
declare i public.kit_items;
begin
  select * into i from public.kit_items where id = new.item_id for update;
  if not found or not public.kit_is_faulty(i.condition, i.unusable) then
    raise exception 'Nothing is marked as wrong with this any more, so it has no fix status.' using errcode = 'P0001';
  end if;
  new.at := now();
  new.by_name := (select full_name from public.profiles where id = auth.uid());
  new.comment := nullif(btrim(new.comment), '');
  if new.comment is null and new.status is not distinct from i.fix_status then
    raise exception 'Write a comment or change the status first.' using errcode = 'P0001';
  end if;
  if new.status = 'fixed' then
    update public.kit_items set condition = 'good', unusable = 0, fault = null where id = i.id;
  else
    update public.kit_items set fix_status = new.status where id = i.id;
  end if;
  return new;
end $$;
revoke all on function public.kit_add_fix_note() from public, anon, authenticated;
create trigger kit_add_fix_note before insert on public.kit_fix_notes
  for each row execute function public.kit_add_fix_note();

-- Staff can read and add comments. Nobody can alter one afterwards.
alter table public.kit_fix_notes enable row level security;
revoke all on public.kit_fix_notes from anon, authenticated;
grant select, insert on public.kit_fix_notes to authenticated;
create policy "kit: staff read" on public.kit_fix_notes for select to authenticated
  using ((select public.kit_is_staff()));
create policy "kit: staff add" on public.kit_fix_notes for insert to authenticated
  with check ((select public.kit_is_staff()));

commit;
