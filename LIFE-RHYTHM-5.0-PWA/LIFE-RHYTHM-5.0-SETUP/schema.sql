-- Run once in a new Supabase project. App tables are not directly accessible.
begin;
create table public.lr_spaces (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
 name text not null check (char_length(name) between 1 and 80), personal boolean not null default false,
 data jsonb not null default '{}'::jsonb, rev bigint not null default 0, updated_at timestamptz not null default now()
);
create unique index lr_one_personal on public.lr_spaces(owner_id) where personal;
create table public.lr_members(space_id uuid references public.lr_spaces(id) on delete cascade, user_id uuid references auth.users(id) on delete cascade, primary key(space_id,user_id));
create table public.lr_invites(space_id uuid references public.lr_spaces(id) on delete cascade, email text not null, created_at timestamptz default now(), primary key(space_id,email));
alter table public.lr_spaces enable row level security;
alter table public.lr_members enable row level security;
alter table public.lr_invites enable row level security;
revoke all on public.lr_spaces,public.lr_members,public.lr_invites from anon,authenticated;
create function public.lr_list() returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); result jsonb;
begin
 if u is null then raise exception 'login required'; end if;
 insert into public.lr_spaces(owner_id,name,personal) values(u,'개인 캘린더',true) on conflict(owner_id) where personal do nothing;
 select coalesce(jsonb_agg(jsonb_build_object('id',s.id,'name',s.name,'personal',s.personal,'owner',s.owner_id=u) order by s.personal desc,s.name),'[]'::jsonb) into result from public.lr_spaces s where s.owner_id=u or exists(select 1 from public.lr_members m where m.space_id=s.id and m.user_id=u);
 return result;
end $$;
create function public.lr_get(p_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare r jsonb;
begin
 select jsonb_build_object('data',s.data,'rev',s.rev,'updated_at',s.updated_at) into r from public.lr_spaces s where s.id=p_id and (s.owner_id=auth.uid() or exists(select 1 from public.lr_members m where m.space_id=s.id and m.user_id=auth.uid()));
 if r is null then raise exception 'access denied'; end if; return r;
end $$;
create function public.lr_save(p_id uuid,p_rev bigint,p_data jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
declare r bigint;
begin
 if auth.uid() is null then raise exception 'login required'; end if;
 if jsonb_typeof(p_data) is distinct from 'object' or jsonb_typeof(p_data->'items') is distinct from 'array' or jsonb_typeof(p_data->'goals') is distinct from 'array' or octet_length(p_data::text)>16000000 then raise exception 'invalid or oversized data'; end if;
 update public.lr_spaces s set data=p_data,rev=s.rev+1,updated_at=now() where s.id=p_id and s.rev=p_rev and (s.owner_id=auth.uid() or exists(select 1 from public.lr_members m where m.space_id=s.id and m.user_id=auth.uid())) returning s.rev into r;
 if r is null then return jsonb_build_object('ok',false); end if; return jsonb_build_object('ok',true,'rev',r);
end $$;
create function public.lr_create(p_name text) returns uuid language plpgsql security definer set search_path='' as $$
declare r uuid; begin
 if auth.uid() is null then raise exception 'login required'; end if;
 insert into public.lr_spaces(owner_id,name) values(auth.uid(),trim(p_name)) returning id into r; return r;
end $$;
create function public.lr_invite(p_id uuid,p_email text) returns void language plpgsql security definer set search_path='' as $$
begin
 if not exists(select 1 from public.lr_spaces s where s.id=p_id and s.owner_id=auth.uid() and not s.personal) then raise exception 'owner required'; end if;
 if char_length(trim(p_email))>254 or position('@' in p_email)=0 then raise exception 'invalid email'; end if;
 insert into public.lr_invites(space_id,email) values(p_id,lower(trim(p_email))) on conflict do nothing;
end $$;
create function public.lr_invitations() returns jsonb language sql security definer set search_path='' as $$
 select coalesce(jsonb_agg(jsonb_build_object('id',s.id,'name',s.name)),'[]'::jsonb) from public.lr_invites i join public.lr_spaces s on s.id=i.space_id join auth.users u on u.id=auth.uid() and u.email_confirmed_at is not null and lower(u.email)=i.email;
$$;
create function public.lr_accept(p_id uuid) returns void language plpgsql security definer set search_path='' as $$
declare e text; begin
 select lower(email) into e from auth.users where id=auth.uid() and email_confirmed_at is not null;
 if e is null or not exists(select 1 from public.lr_invites i where i.space_id=p_id and i.email=e) then raise exception 'invite required'; end if;
 insert into public.lr_members(space_id,user_id) values(p_id,auth.uid()) on conflict do nothing;
 delete from public.lr_invites where space_id=p_id and email=e;
end $$;
create function public.lr_people(p_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if not exists(select 1 from public.lr_spaces s where s.id=p_id and s.owner_id=auth.uid() and not s.personal) then raise exception 'owner required'; end if;
 return jsonb_build_object('members',(select coalesce(jsonb_agg(jsonb_build_object('id',u.id,'email',u.email)),'[]'::jsonb) from public.lr_members m join auth.users u on u.id=m.user_id where m.space_id=p_id),'invites',(select coalesce(jsonb_agg(email),'[]'::jsonb) from public.lr_invites where space_id=p_id));
end $$;
create function public.lr_remove(p_id uuid,p_user uuid) returns void language plpgsql security definer set search_path='' as $$
begin
 if not exists(select 1 from public.lr_spaces s where s.id=p_id and s.owner_id=auth.uid() and not s.personal) then raise exception 'owner required'; end if;
 delete from public.lr_members where space_id=p_id and user_id=p_user;
end $$;
create function public.lr_cancel(p_id uuid,p_email text) returns void language plpgsql security definer set search_path='' as $$
begin
 if not exists(select 1 from public.lr_spaces s where s.id=p_id and s.owner_id=auth.uid() and not s.personal) then raise exception 'owner required'; end if;
 delete from public.lr_invites where space_id=p_id and email=lower(trim(p_email));
end $$;
revoke all on function public.lr_list(),public.lr_get(uuid),public.lr_save(uuid,bigint,jsonb),public.lr_create(text),public.lr_invite(uuid,text),public.lr_invitations(),public.lr_accept(uuid),public.lr_people(uuid),public.lr_remove(uuid,uuid),public.lr_cancel(uuid,text) from public,anon;
grant execute on function public.lr_list(),public.lr_get(uuid),public.lr_save(uuid,bigint,jsonb),public.lr_create(text),public.lr_invite(uuid,text),public.lr_invitations(),public.lr_accept(uuid),public.lr_people(uuid),public.lr_remove(uuid,uuid),public.lr_cancel(uuid,text) to authenticated;
commit;
