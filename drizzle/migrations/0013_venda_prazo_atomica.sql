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
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE v_sale_id uuid; v_total numeric(12,2):=0; v_item jsonb; v_qty integer; v_price numeric(10,2); v_product uuid;
BEGIN
 IF NOT public.is_active_member() THEN RAISE EXCEPTION 'Sem permissao para registrar venda'; END IF;
 IF p_items IS NULL OR jsonb_typeof(p_items)<>'array' OR jsonb_array_length(p_items)=0 THEN RAISE EXCEPTION 'Informe os produtos da venda'; END IF;
 IF p_payment IS NULL OR p_payment NOT IN ('pix','dinheiro','prazo') THEN RAISE EXCEPTION 'Forma de pagamento invalida'; END IF;
 IF p_payment = 'prazo' AND p_due_date IS NULL THEN RAISE EXCEPTION 'Informe a data de vencimento'; END IF;
 INSERT INTO public.sales(seller_id,customer_name,payment_method,total,photo_url,signature_url,latitude,longitude,due_date)
 VALUES(auth.uid(),p_customer,p_payment,0,p_photo,p_signature,p_latitude,p_longitude,CASE WHEN p_payment='prazo' THEN p_due_date ELSE NULL END)
 RETURNING id INTO v_sale_id;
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

REVOKE EXECUTE ON FUNCTION public.register_sale(jsonb, text, text, double precision, double precision, text, text, date) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.register_sale(jsonb, text, text, double precision, double precision, text, text, date) TO authenticated, service_role;

DROP FUNCTION public.register_sale(jsonb, text, text, double precision, double precision, text, text);