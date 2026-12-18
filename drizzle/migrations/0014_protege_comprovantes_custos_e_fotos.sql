CREATE OR REPLACE FUNCTION public.get_product_costs()
RETURNS TABLE(product_id uuid, unit_cost numeric)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  IF NOT public.is_active_member() OR NOT public.has_role(auth.uid(), 'owner'::public.app_role) THEN
    RAISE EXCEPTION 'Apenas o dono pode consultar os custos';
  END IF;
  RETURN QUERY
    SELECT p.id, p.unit_cost
    FROM public.products AS p
    ORDER BY p.name;
END;
$function$;

REVOKE ALL ON FUNCTION public.get_product_costs() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_product_costs() TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.register_sale(
  p_items jsonb,
  p_customer text DEFAULT NULL,
  p_payment text DEFAULT 'pix',
  p_latitude double precision DEFAULT NULL,
  p_longitude double precision DEFAULT NULL,
  p_photo text DEFAULT NULL,
  p_signature text DEFAULT NULL,
  p_due_date date DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_sale_id uuid;
  v_total numeric(12,2) := 0;
  v_item jsonb;
  v_qty integer;
  v_price numeric(10,2);
  v_product uuid;
BEGIN
  IF NOT public.is_active_member() THEN
    RAISE EXCEPTION 'Sem permissao para registrar venda';
  END IF;
  IF p_items IS NULL OR jsonb_typeof(p_items) <> 'array' OR jsonb_array_length(p_items) = 0 THEN
    RAISE EXCEPTION 'Informe os produtos da venda';
  END IF;
  IF p_payment IS NULL OR p_payment NOT IN ('pix','dinheiro','prazo') THEN
    RAISE EXCEPTION 'Forma de pagamento invalida';
  END IF;
  IF p_payment = 'prazo' AND p_due_date IS NULL THEN
    RAISE EXCEPTION 'Informe a data de vencimento';
  END IF;
  IF p_photo IS NOT NULL AND p_photo !~ ('^' || auth.uid()::text || '/[A-Za-z0-9][A-Za-z0-9._-]{0,159}$') THEN
    RAISE EXCEPTION 'A foto deve pertencer ao usuario autenticado';
  END IF;
  IF p_signature IS NOT NULL AND p_signature !~ ('^' || auth.uid()::text || '/[A-Za-z0-9][A-Za-z0-9._-]{0,159}$') THEN
    RAISE EXCEPTION 'A assinatura deve pertencer ao usuario autenticado';
  END IF;

  INSERT INTO public.sales(
    seller_id, customer_name, payment_method, total, photo_url, signature_url,
    latitude, longitude, due_date, registered_by
  )
  VALUES(
    auth.uid(), p_customer, p_payment, 0, p_photo, p_signature,
    p_latitude, p_longitude,
    CASE WHEN p_payment = 'prazo' THEN p_due_date ELSE NULL END,
    auth.uid()
  )
  RETURNING id INTO v_sale_id;

  FOR v_item IN SELECT value FROM jsonb_array_elements(p_items) ORDER BY value->>'product_id' LOOP
    v_qty := (v_item->>'quantity')::integer;
    v_product := (v_item->>'product_id')::uuid;
    IF v_qty IS NULL OR v_qty <= 0 OR v_qty > 10000 THEN
      RAISE EXCEPTION 'Quantidade invalida';
    END IF;
    UPDATE public.seller_stock
    SET quantity = quantity - v_qty, updated_at = now()
    WHERE seller_id = auth.uid() AND product_id = v_product AND quantity >= v_qty;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'Estoque do vendedor insuficiente';
    END IF;
    SELECT sale_price INTO v_price FROM public.products WHERE id = v_product;
    v_total := v_total + v_price * v_qty;
    INSERT INTO public.sale_items(sale_id, product_id, quantity, unit_price)
    VALUES(v_sale_id, v_product, v_qty, v_price);
    INSERT INTO public.movements(product_id, type, quantity, actor_id, seller_id)
    VALUES(v_product, 'venda', v_qty, auth.uid(), auth.uid());
  END LOOP;
  UPDATE public.sales SET total = v_total WHERE id = v_sale_id;
  RETURN v_sale_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.register_sale(jsonb,text,text,double precision,double precision,text,text,date) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.register_sale(jsonb,text,text,double precision,double precision,text,text,date) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.register_sale_for_seller(
  p_seller_id uuid,
  p_total numeric,
  p_payment text,
  p_photo text DEFAULT NULL,
  p_customer text DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_id uuid;
  v_campaign public.campaigns%rowtype;
BEGIN
  IF NOT (public.has_role(auth.uid(), 'owner'::public.app_role) OR public.is_team_supervisor(auth.uid(), p_seller_id)) THEN
    RAISE EXCEPTION 'Sem permissao para registrar venda deste vendedor';
  END IF;
  IF p_total IS NULL OR p_total <= 0 THEN
    RAISE EXCEPTION 'Informe o valor da venda';
  END IF;
  IF p_payment NOT IN ('pix','dinheiro','prazo') THEN
    RAISE EXCEPTION 'Forma de pagamento invalida';
  END IF;
  IF p_photo IS NOT NULL AND p_photo !~ ('^' || auth.uid()::text || '/[A-Za-z0-9][A-Za-z0-9._-]{0,159}$') THEN
    RAISE EXCEPTION 'A foto deve pertencer ao usuario autenticado';
  END IF;

  SELECT * INTO v_campaign FROM public.campaigns
  WHERE status = 'ativa' AND current_date BETWEEN start_date AND end_date
  ORDER BY start_date DESC LIMIT 1;

  INSERT INTO public.sales(
    seller_id, customer_name, payment_method, total, campaign_id, day_number,
    photo_url, registered_by
  )
  VALUES(
    p_seller_id, p_customer, p_payment, p_total, v_campaign.id,
    CASE WHEN v_campaign.id IS NULL THEN NULL ELSE (current_date - v_campaign.start_date)::int + 1 END,
    p_photo, auth.uid()
  )
  RETURNING id INTO v_id;
  RETURN v_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.register_sale_for_seller(uuid,numeric,text,text,text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.register_sale_for_seller(uuid,numeric,text,text,text) TO authenticated, service_role;

REVOKE SELECT ON public.products FROM authenticated;
GRANT SELECT (
  id, barcode, name, category, sale_price, central_stock,
  low_stock_threshold, created_at, image_url, description
) ON public.products TO authenticated;