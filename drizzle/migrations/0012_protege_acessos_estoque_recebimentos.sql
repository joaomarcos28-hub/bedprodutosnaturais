CREATE OR REPLACE FUNCTION public.is_active_member()
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
 SELECT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.active)
 AND EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = auth.uid());
$$;
REVOKE ALL ON FUNCTION public.is_active_member() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_active_member() TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.has_role(_user_id uuid, _role public.app_role)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
 SELECT _user_id = auth.uid() AND public.is_active_member()
 AND EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = _user_id AND role = _role);
$$;
CREATE OR REPLACE FUNCTION public.is_team_supervisor(p_supervisor uuid, p_seller uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
 SELECT p_supervisor = auth.uid() AND public.has_role(p_supervisor, 'supervisor') AND EXISTS (
 SELECT 1 FROM public.profiles p JOIN public.teams t ON p.team_id=t.id
 WHERE p.id=p_seller AND p.active AND t.supervisor_id=p_supervisor);
$$;

DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['profiles','user_roles','teams','products','seller_stock','movements','sales','sale_items','location_pings','campaigns'] LOOP
 EXECUTE format('CREATE POLICY "Acesso exige membro ativo" ON public.%I AS RESTRICTIVE FOR ALL TO authenticated USING ((select public.is_active_member())) WITH CHECK ((select public.is_active_member()))',t);
 END LOOP;
END $$;

CREATE OR REPLACE FUNCTION public.protect_profile_membership()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
 IF current_setting('role',true) IN ('authenticated','anon') AND NOT public.has_role(auth.uid(),'owner') THEN
  IF TG_OP='INSERT' THEN
   IF NEW.team_id IS NOT NULL OR NEW.active IS DISTINCT FROM true THEN RAISE EXCEPTION 'Apenas o dono pode definir equipe e acesso'; END IF;
  ELSIF NEW.team_id IS DISTINCT FROM OLD.team_id OR NEW.active IS DISTINCT FROM OLD.active OR NEW.id IS DISTINCT FROM OLD.id THEN
   RAISE EXCEPTION 'Apenas o dono pode alterar equipe e acesso';
  END IF;
 END IF;
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.protect_profile_membership() FROM PUBLIC, anon, authenticated;
CREATE TRIGGER protect_profile_membership BEFORE INSERT OR UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION public.protect_profile_membership();

CREATE OR REPLACE FUNCTION public.mark_sale_paid(p_sale_id uuid,p_paid boolean)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
 IF NOT (public.has_role(auth.uid(),'owner') OR EXISTS (
 SELECT 1 FROM public.sales s WHERE s.id=p_sale_id AND public.is_team_supervisor(auth.uid(),s.seller_id))) THEN
 RAISE EXCEPTION 'Apenas o dono ou supervisor da equipe pode confirmar recebimentos'; END IF;
 IF p_paid IS NULL THEN RAISE EXCEPTION 'Informe o estado do pagamento'; END IF;
 UPDATE public.sales SET paid_at=CASE WHEN p_paid THEN now() ELSE NULL END WHERE id=p_sale_id AND payment_method='prazo';
END $$;

ALTER POLICY "Supervisor cria campanhas" ON public.campaigns WITH CHECK (public.has_role(auth.uid(),'supervisor') AND supervisor_id=auth.uid());
ALTER POLICY "Supervisor atualiza campanhas" ON public.campaigns USING (public.has_role(auth.uid(),'supervisor') AND supervisor_id=auth.uid()) WITH CHECK (public.has_role(auth.uid(),'supervisor') AND supervisor_id=auth.uid());
ALTER POLICY "Supervisor atualiza equipe" ON public.teams USING (public.has_role(auth.uid(),'supervisor') AND supervisor_id=auth.uid()) WITH CHECK (public.has_role(auth.uid(),'supervisor') AND supervisor_id=auth.uid());

CREATE OR REPLACE FUNCTION public.assign_team_campaign()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE c public.campaigns%rowtype;
BEGIN
 SELECT ca.* INTO c FROM public.campaigns ca JOIN public.teams t ON t.supervisor_id=ca.supervisor_id
 JOIN public.profiles p ON p.team_id=t.id WHERE p.id=NEW.seller_id AND p.active
 AND ca.status='ativa' AND current_date BETWEEN ca.start_date AND ca.end_date
 ORDER BY ca.start_date DESC,ca.created_at DESC,ca.id LIMIT 1;
 NEW.campaign_id:=c.id;
 NEW.day_number:=CASE WHEN c.id IS NULL THEN NULL ELSE (current_date-c.start_date)+1 END;
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.assign_team_campaign() FROM PUBLIC, anon, authenticated;
CREATE TRIGGER assign_team_campaign BEFORE INSERT ON public.sales FOR EACH ROW EXECUTE FUNCTION public.assign_team_campaign();

CREATE OR REPLACE FUNCTION public.deliver_to_seller(p_seller_id uuid,p_items jsonb)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE v_item jsonb; v_qty integer; v_product uuid;
BEGIN
 IF NOT (public.has_role(auth.uid(),'owner') OR public.is_team_supervisor(auth.uid(),p_seller_id)) THEN RAISE EXCEPTION 'Sem permissao para entregar estoque'; END IF;
 IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id=p_seller_id AND active) THEN RAISE EXCEPTION 'Vendedor inativo'; END IF;
 IF p_items IS NULL OR jsonb_typeof(p_items)<>'array' OR jsonb_array_length(p_items)=0 THEN RAISE EXCEPTION 'Informe os produtos'; END IF;
 FOR v_item IN SELECT value FROM jsonb_array_elements(p_items) ORDER BY value->>'product_id' LOOP
  v_qty:=(v_item->>'quantity')::integer; v_product:=(v_item->>'product_id')::uuid;
  IF v_qty IS NULL OR v_qty<=0 OR v_qty>10000 THEN RAISE EXCEPTION 'Quantidade invalida'; END IF;
  UPDATE public.products SET central_stock=central_stock-v_qty WHERE id=v_product AND central_stock>=v_qty;
  IF NOT FOUND THEN RAISE EXCEPTION 'Estoque central insuficiente'; END IF;
  INSERT INTO public.seller_stock(seller_id,product_id,quantity) VALUES(p_seller_id,v_product,v_qty)
  ON CONFLICT(seller_id,product_id) DO UPDATE SET quantity=public.seller_stock.quantity+excluded.quantity,updated_at=now();
  INSERT INTO public.movements(product_id,type,quantity,actor_id,seller_id) VALUES(v_product,'entrega_vendedor',v_qty,auth.uid(),p_seller_id);
 END LOOP;
END $$;

CREATE OR REPLACE FUNCTION public.register_sale(p_items jsonb,p_customer text DEFAULT NULL,p_payment text DEFAULT 'pix',p_latitude double precision DEFAULT NULL,p_longitude double precision DEFAULT NULL,p_photo text DEFAULT NULL,p_signature text DEFAULT NULL)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE v_sale_id uuid; v_total numeric(12,2):=0; v_item jsonb; v_qty integer; v_price numeric(10,2); v_product uuid;
BEGIN
 IF NOT public.is_active_member() THEN RAISE EXCEPTION 'Sem permissao para registrar venda'; END IF;
 IF p_items IS NULL OR jsonb_typeof(p_items)<>'array' OR jsonb_array_length(p_items)=0 THEN RAISE EXCEPTION 'Informe os produtos da venda'; END IF;
 IF p_payment IS NULL OR p_payment NOT IN ('pix','dinheiro','prazo') THEN RAISE EXCEPTION 'Forma de pagamento invalida'; END IF;
 INSERT INTO public.sales(seller_id,customer_name,payment_method,total,photo_url,signature_url,latitude,longitude)
 VALUES(auth.uid(),p_customer,p_payment,0,p_photo,p_signature,p_latitude,p_longitude) RETURNING id INTO v_sale_id;
 FOR v_item IN SELECT value FROM jsonb_array_elements(p_items) ORDER BY value->>'product_id' LOOP
  v_qty:=(v_item->>'quantity')::integer; v_product:=(v_item->>'product_id')::uuid;
  IF v_qty IS NULL OR v_qty<=0 OR v_qty>10000 THEN RAISE EXCEPTION 'Quantidade invalida'; END IF;
  UPDATE public.seller_stock SET quantity=quantity-v_qty,updated_at=now() WHERE seller_id=auth.uid() AND product_id=v_product AND quantity>=v_qty;
  IF NOT FOUND THEN RAISE EXCEPTION 'Estoque do vendedor insuficiente'; END IF;
  SELECT sale_price INTO v_price FROM public.products WHERE id=v_product;
  v_total:=v_total+v_price*v_qty;
  INSERT INTO public.sale_items(sale_id,product_id,quantity,unit_price) VALUES(v_sale_id,v_product,v_qty,v_price);
  INSERT INTO public.movements(product_id,type,quantity,actor_id,seller_id) VALUES(v_product,'venda',v_qty,auth.uid(),auth.uid());
 END LOOP;
 UPDATE public.sales SET total=v_total WHERE id=v_sale_id;
 RETURN v_sale_id;
END $$;

DROP POLICY IF EXISTS "Leitura de comprovantes" ON storage.objects;
CREATE POLICY "Comprovantes somente por consulta autorizada" ON storage.objects AS RESTRICTIVE FOR SELECT TO authenticated USING (bucket_id<>'receipts');
CREATE POLICY "Arquivos exigem membro ativo" ON storage.objects AS RESTRICTIVE FOR ALL TO authenticated USING ((select public.is_active_member())) WITH CHECK ((select public.is_active_member()));