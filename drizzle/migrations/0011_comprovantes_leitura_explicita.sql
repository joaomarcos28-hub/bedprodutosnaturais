drop policy if exists "Leitura de comprovantes" on storage.objects;
create policy "Leitura de comprovantes" on storage.objects for select to authenticated
using (
  bucket_id = 'receipts' and (
    owner_id = (select auth.uid()::text)
    or exists (
      select 1 from public.sales s
      where (s.photo_url = storage.objects.name or s.signature_url = storage.objects.name)
        and (s.seller_id = (select auth.uid())
             or public.has_role((select auth.uid()), 'owner')
             or public.is_team_supervisor((select auth.uid()), s.seller_id))
    )
  )
);