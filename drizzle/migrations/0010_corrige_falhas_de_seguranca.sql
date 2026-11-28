create or replace function public.has_role(_user_id uuid, _role public.app_role)
returns boolean language sql stable security definer set search_path = public as $$
  select _user_id = auth.uid()
     and exists (select 1 from public.user_roles where user_id = _user_id and role = _role);
$$;
revoke execute on function public.has_role(uuid, public.app_role) from public, anon;
grant execute on function public.has_role(uuid, public.app_role) to authenticated, service_role;

create or replace function public.is_team_supervisor(p_supervisor uuid, p_seller uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select p_supervisor = auth.uid() and exists (
    select 1 from public.profiles p join public.teams t on p.team_id = t.id
    where p.id = p_seller and t.supervisor_id = p_supervisor
  );
$$;
revoke execute on function public.is_team_supervisor(uuid, uuid) from public, anon;
grant execute on function public.is_team_supervisor(uuid, uuid) to authenticated, service_role;

create or replace function public.ensure_profile(p_full_name text)
returns void language plpgsql security definer set search_path = public as $$
declare v_name text;
begin
  if auth.uid() is null then raise exception 'Nao autenticado'; end if;
  v_name := coalesce(nullif(trim(p_full_name), ''), split_part(coalesce(auth.email(), ''), '@', 1));
  insert into public.profiles (id, full_name) values (auth.uid(), v_name)
  on conflict (id) do update set full_name = coalesce(nullif(trim(p_full_name), ''), public.profiles.full_name);
end $$;
revoke execute on function public.ensure_profile(text) from public, anon;
grant execute on function public.ensure_profile(text) to authenticated;

create or replace function public.register_sale(p_items jsonb, p_customer text default null, p_payment text default 'pix', p_latitude double precision default null, p_longitude double precision default null, p_photo text default null, p_signature text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  v_sale_id uuid;
  v_total numeric(12,2) := 0;
  v_item jsonb;
  v_qty int;
  v_price numeric(10,2);
  v_campaign public.campaigns%rowtype;
begin
  if not exists (select 1 from public.user_roles where user_id = auth.uid()) then
    raise exception 'Sem permissao para registrar venda';
  end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'Informe os produtos da venda';
  end if;
  for v_item in select * from jsonb_array_elements(p_items) loop
    v_qty := (v_item->>'quantity')::int;
    if v_qty is null or v_qty <= 0 or v_qty > 10000 then
      raise exception 'Quantidade invalida';
    end if;
  end loop;

  select * into v_campaign from public.campaigns
  where status = 'ativa' and current_date between start_date and end_date
  order by start_date desc limit 1;

  insert into public.sales (seller_id, customer_name, payment_method, total, campaign_id, day_number, photo_url, signature_url, latitude, longitude)
  values (auth.uid(), p_customer, p_payment, 0, v_campaign.id,
    case when v_campaign.id is null then null else (current_date - v_campaign.start_date)::int + 1 end,
    p_photo, p_signature, p_latitude, p_longitude)
  returning id into v_sale_id;

  for v_item in select * from jsonb_array_elements(p_items) loop
    v_qty := (v_item->>'quantity')::int;
    select sale_price into v_price from public.products where id = (v_item->>'product_id')::uuid;
    v_price := coalesce(v_price, 0);
    v_total := v_total + v_price * v_qty;
    insert into public.sale_items (sale_id, product_id, quantity, unit_price)
    values (v_sale_id, (v_item->>'product_id')::uuid, v_qty, v_price);
    update public.seller_stock set quantity = quantity - v_qty, updated_at = now()
    where seller_id = auth.uid() and product_id = (v_item->>'product_id')::uuid;
    insert into public.movements (product_id, type, quantity, actor_id, seller_id)
    values ((v_item->>'product_id')::uuid, 'venda', v_qty, auth.uid(), auth.uid());
  end loop;

  update public.sales set total = v_total where id = v_sale_id;
  return v_sale_id;
end $$;
revoke execute on function public.register_sale(jsonb, text, text, double precision, double precision, text, text) from public, anon;
grant execute on function public.register_sale(jsonb, text, text, double precision, double precision, text, text) to authenticated;

create or replace function public.deliver_to_seller(p_seller_id uuid, p_items jsonb)
returns void language plpgsql security definer set search_path = public as $$
declare v_item jsonb; v_qty int;
begin
  if not (public.has_role(auth.uid(), 'owner') or public.is_team_supervisor(auth.uid(), p_seller_id)) then
    raise exception 'Sem permissao para entregar estoque';
  end if;
  for v_item in select * from jsonb_array_elements(p_items) loop
    v_qty := (v_item->>'quantity')::int;
    if v_qty is null or v_qty <= 0 or v_qty > 10000 then
      raise exception 'Quantidade invalida';
    end if;
  end loop;
  for v_item in select * from jsonb_array_elements(p_items) loop
    v_qty := (v_item->>'quantity')::int;
    update public.products set central_stock = central_stock - v_qty where id = (v_item->>'product_id')::uuid;
    insert into public.seller_stock (seller_id, product_id, quantity)
    values (p_seller_id, (v_item->>'product_id')::uuid, v_qty)
    on conflict (seller_id, product_id)
    do update set quantity = public.seller_stock.quantity + excluded.quantity, updated_at = now();
    insert into public.movements (product_id, type, quantity, actor_id, seller_id)
    values ((v_item->>'product_id')::uuid, 'entrega_vendedor', v_qty, auth.uid(), p_seller_id);
  end loop;
end $$;
revoke execute on function public.deliver_to_seller(uuid, jsonb) from public, anon;
grant execute on function public.deliver_to_seller(uuid, jsonb) to authenticated;

revoke execute on function public.adjust_central_stock(uuid, integer, text) from public, anon;
grant execute on function public.adjust_central_stock(uuid, integer, text) to authenticated;

drop policy if exists "Upload de comprovantes" on storage.objects;
create policy "Upload de comprovantes" on storage.objects for insert to authenticated
with check (bucket_id = 'receipts' and (storage.foldername(name))[1] = (select auth.uid()::text));

drop policy if exists "Leitura de comprovantes" on storage.objects;
create policy "Leitura de comprovantes" on storage.objects for select to authenticated
using (
  bucket_id = 'receipts' and (
    owner_id = (select auth.uid()::text)
    or exists (select 1 from public.sales s where s.photo_url = storage.objects.name or s.signature_url = storage.objects.name)
  )
);