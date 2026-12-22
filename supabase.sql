create table if not exists tracks (id bigint generated always as identity primary key, created_at timestamptz default now(), title text, artist text, audio_url text, file_path text, user_id uuid);
alter table tracks add column if not exists cover_url text;
alter table tracks add column if not exists approved boolean not null default true;
alter table tracks alter column approved set default false;
create table if not exists chat_messages (id bigint generated always as identity primary key, created_at timestamptz default now(), user_id uuid not null, name text not null check (char_length(name) <= 30), avatar text not null check (char_length(avatar) <= 8), body text not null check (char_length(body) <= 300));
alter table tracks enable row level security;
alter table chat_messages enable row level security;
do $$ declare p record; begin
  for p in select policyname, tablename from pg_policies where schemaname='public' and tablename in ('tracks','chat_messages') loop
    execute format('drop policy %I on %I', p.policyname, p.tablename);
  end loop;
end $$;
create policy t_read on tracks for select using (approved or user_id = auth.uid());
create policy t_add on tracks for insert to authenticated with check (user_id = auth.uid() and not approved);
create policy t_del on tracks for delete to authenticated using (user_id = auth.uid());
create policy c_read on chat_messages for select using (true);
create policy c_add on chat_messages for insert to authenticated with check (user_id = auth.uid());
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('audio','audio',true,15728640,array['audio/*','image/jpeg','image/png','image/webp'])
on conflict (id) do update set public=true, file_size_limit=excluded.file_size_limit, allowed_mime_types=excluded.allowed_mime_types;
drop policy if exists pt_upload on storage.objects;
create policy pt_upload on storage.objects for insert to authenticated with check (bucket_id='audio' and (storage.foldername(name))[1] = auth.uid()::text);
