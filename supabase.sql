create table public.board(
  id uuid primary key,
  name text not null check (char_length(name) between 1 and 30),
  gold int not null check (gold between 0 and 12),
  tasks jsonb not null check (jsonb_typeof(tasks)='array' and pg_column_size(tasks) < 20000)
);
create table public.board_keys(
  id uuid primary key references public.board(id) on delete cascade,
  key uuid not null
);
alter table public.board enable row level security;
alter table public.board_keys enable row level security;
create policy "read board" on public.board for select using (true);
grant select on public.board to anon;

create function public.save_board(p_id uuid, p_key uuid, p_name text, p_gold int, p_tasks jsonb)
returns void language plpgsql security definer set search_path = public as $$
begin
  if exists(select 1 from board where id=p_id) then
    if not exists(select 1 from board_keys where id=p_id and key=p_key) then raise exception 'not yours'; end if;
    update board set name=p_name, gold=p_gold, tasks=p_tasks where id=p_id;
  else
    insert into board values(p_id,p_name,p_gold,p_tasks);
    insert into board_keys values(p_id,p_key);
  end if;
end $$;

create function public.leave_board(p_id uuid, p_key uuid)
returns void language sql security definer set search_path = public as $$
  delete from board where id=p_id and exists(select 1 from board_keys where id=p_id and key=p_key);
$$;

grant execute on function public.save_board(uuid,uuid,text,int,jsonb) to anon;
grant execute on function public.leave_board(uuid,uuid) to anon;
