drop policy if exists "kf_staff" on kaalmofund_state;
create policy "kf_staff" on kaalmofund_state for all to authenticated
 using ((auth.jwt()->'app_metadata'->>'role') in ('admin','officer','cashier','treasurer','staff'))
 with check ((auth.jwt()->'app_metadata'->>'role') in ('admin','officer','cashier','treasurer','staff'));

-- Maamulaha kaliya ayaa ansixin kara
create or replace function kf_check() returns trigger language plpgsql as $$
declare k text; n jsonb; o jsonb;
begin
 if coalesce(auth.jwt()->'app_metadata'->>'role','') = 'admin' or auth.uid() is null then return new; end if;
 if tg_op = 'INSERT' then raise exception 'Maamule kaliya'; end if;
 foreach k in array array['loans','investments'] loop
  for n in select * from jsonb_array_elements(coalesce(new.data->k,'[]')) loop
   select v into o from jsonb_array_elements(coalesce(old.data->k,'[]')) v where v->>'id' = n->>'id';
   if o is null then
    if n->>'status' is distinct from 'pending' then raise exception 'Ansixin maamule ayaa loo baahan yahay'; end if;
   elsif n->'amount' is distinct from o->'amount' or n->'memberId' is distinct from o->'memberId'
    or (o->>'status' in ('pending','rejected') and n->>'status' is distinct from o->>'status')
    or (o->>'status' in ('active','done') and n->>'status' not in ('active','done'))
   then raise exception 'Isbeddelkan lama oggola'; end if;
  end loop;
  if exists (select 1 from jsonb_array_elements(coalesce(old.data->k,'[]')) a where not exists
    (select 1 from jsonb_array_elements(coalesce(new.data->k,'[]')) b where b->>'id' = a->>'id'))
  then raise exception 'Tirtirid maamule kaliya'; end if;
 end loop;
 if exists (select 1 from jsonb_array_elements(coalesce(new.data->'tx','[]')) t where t->>'type' in ('loan_out','invest')
   and not exists (select 1 from jsonb_array_elements(coalesce(old.data->'tx','[]')) p where p = t))
 then raise exception 'Bixinta amaahda/maalgelinta maamule kaliya'; end if;
 return new;
end $$;
drop trigger if exists kf_check on kaalmofund_state;
create trigger kf_check before insert or update on kaalmofund_state for each row execute function kf_check();

-- Macmiilku wuxuu arkaa xogtiisa kaliya
create or replace function kf_my_data() returns jsonb language sql security definer set search_path = public as $$
 with me as (select auth.jwt()->'app_metadata'->>'member_id' id, auth.jwt()->'app_metadata'->>'role' r)
 select jsonb_object_agg(k, coalesce((select jsonb_agg(v - 'guarantor') from jsonb_array_elements(s.data->k) v, me
   where me.r = 'subscriber' and v->>(case k when 'members' then 'id' else 'memberId' end) = me.id), '[]'))
 from kaalmofund_state s, unnest(array['members','tx','loans','investments','docs']) k where s.id = 1
$$;
revoke all on function kf_my_data() from public, anon;
grant execute on function kf_my_data() to authenticated;
