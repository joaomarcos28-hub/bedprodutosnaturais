<!-- LOVABLE:BEGIN -->
> [!IMPORTANT]
> This project is connected to [Lovable](https://lovable.dev). Avoid rewriting
> published git history — force pushing, or rebasing/amending/squashing commits
> that are already pushed — as it rewrites history on Lovable's side and the
> user will likely lose their project history.
>
> Commits you push to the connected branch sync back to Lovable and show up in
> the editor, so keep the branch in a working state.
<!-- LOVABLE:END -->

- Keep the entry screen's brand, contacts and access form in normal document flow with a mobile-first grid; this prevents overlap on short screens and when the on-screen keyboard opens.
- Gate database access with a restrictive active-membership policy and protect membership fields with a trigger; existing tokens must lose access immediately after removal.
- Read receipt bytes only through an authenticated server function after sale-level RLS authorization and require each object path to belong to the sale's registrar; signed storage capabilities cannot enforce immediate removal.
- Expose product columns to authenticated members through explicit column grants excluding unit_cost; owner-only costs go through get_product_costs with active owner checks.
- Serve product image bytes only after an active-member product read; never issue signed product-image URLs that survive membership removal.
- Assign campaigns on sale insertion by the seller's team and decrement inventory with conditional atomic updates; client choices and concurrent requests must not corrupt attribution or stock.
- Record credit-sale due dates inside the register_sale transaction and submit each sale with one RPC; a later due-date update could leave a partially completed sale.
