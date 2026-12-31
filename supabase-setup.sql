-- Run all of this in Supabase Dashboard → SQL Editor → New query → Run.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null,
  search_name text not null unique,
  created_at timestamptz not null default now()
);
create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  member1 uuid not null references public.profiles(id) on delete cascade,
  member2 uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint different_members check (member1 <> member2),
  constraint ordered_members check (member1::text < member2::text),
  constraint unique_pair unique (member1, member2)
);
create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  body text not null default '',
  file_path text,
  file_name text,
  file_type text,
  created_at timestamptz not null default now(),
  constraint message_has_content check (length(body) > 0 or file_path is not null)
);

alter table public.profiles enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;

drop policy if exists "signed in can read profiles" on public.profiles;
create policy "signed in can read profiles" on public.profiles for select to authenticated using (true);
drop policy if exists "user creates own profile" on public.profiles;
create policy "user creates own profile" on public.profiles for insert to authenticated with check (auth.uid() = id);
drop policy if exists "user updates own profile" on public.profiles;
create policy "user updates own profile" on public.profiles for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "members read conversations" on public.conversations;
create policy "members read conversations" on public.conversations for select to authenticated using (auth.uid() = member1 or auth.uid() = member2);
drop policy if exists "member creates conversation" on public.conversations;
create policy "member creates conversation" on public.conversations for insert to authenticated with check (auth.uid() = member1 or auth.uid() = member2);

drop policy if exists "members read messages" on public.messages;
create policy "members read messages" on public.messages for select to authenticated using (exists (select 1 from public.conversations c where c.id = conversation_id and auth.uid() in (c.member1,c.member2)));
drop policy if exists "members send messages as self" on public.messages;
create policy "members send messages as self" on public.messages for insert to authenticated with check (sender_id = auth.uid() and exists (select 1 from public.conversations c where c.id = conversation_id and auth.uid() in (c.member1,c.member2)));

-- Private bucket. 100 MiB object cap; increase only if your plan and policies allow it.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('chat-files','chat-files',false,104857600,null)
on conflict (id) do update set public=false,file_size_limit=104857600;

drop policy if exists "chat members download files" on storage.objects;
create policy "chat members download files" on storage.objects for select to authenticated using (
  bucket_id='chat-files' and exists (
    select 1 from public.conversations c
    where c.id::text = (storage.foldername(name))[1]
    and auth.uid() in (c.member1,c.member2)
  )
);
drop policy if exists "chat members upload own files" on storage.objects;
create policy "chat members upload own files" on storage.objects for insert to authenticated with check (
  bucket_id='chat-files'
  and (storage.foldername(name))[2] = auth.uid()::text
  and exists (
    select 1 from public.conversations c
    where c.id::text = (storage.foldername(name))[1]
    and auth.uid() in (c.member1,c.member2)
  )
);

-- Enable realtime events for messages.
do $$ begin
  alter publication supabase_realtime add table public.messages;
exception when duplicate_object then null;
end $$;
