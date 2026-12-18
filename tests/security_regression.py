"""Live security regression tests. Run after `lovable auth-session --json --self`.
Requires an owner session. Uses isolated test accounts and products, removes test
sales/products/campaigns/teams in finally, and disables the test accounts.
"""
import asyncio
import base64
import secrets
import uuid
from playwright.async_api import async_playwright, expect
from lovable_playwright_defaults import signed_in_context

CLIENT = "const {supabase:s}=await import('/src/integrations/supabase/client.ts');"

async def db(page, js, args=None):
    return await page.evaluate('async (a) => {' + CLIENT + js + '}', args)

async def rpc(page, name, args):
    return await db(page, 'const r=await s.rpc(a.name,a.args);return {data:r.data,error:r.error?.message};', {'name':name,'args':args})

async def main():
    run = uuid.uuid4().hex[:12]
    created=[]; teams=[]; products=[]; campaigns=[]; sales=[]; contexts=[]
    async with async_playwright() as p:
        browser=await p.chromium.launch(headless=True)
        owner_context=await signed_in_context(browser)
        owner=await owner_context.new_page()
        await owner.goto('http://localhost:8080/dashboard',wait_until='domcontentloaded')
        await expect(owner.get_by_role('heading',name='Painel do Dono',exact=True)).to_be_visible()
        async def new_user(role, team_id=None):
            email=f'security-{run}-{len(created)}@example.invalid'
            password=secrets.token_urlsafe(24)
            inp={'email':email,'password':password,'fullName':f'Teste segurança {run} {role}','role':role}
            if role=='supervisor': inp['teamName']=f'Teste segurança {run} equipe {len(teams)}'
            else: inp['teamId']=team_id
            result=await owner.evaluate("async (a)=>{const m=await import('/src/lib/users.functions.ts'); const r=await m.createTeamUser({data:a});return {userId:r.userId};}",inp)
            created.append(result['userId'])
            if role=='supervisor':
                team=await db(owner,'const r=await s.from("teams").select("id").eq("supervisor_id",a).single();if(r.error)throw Error(r.error.message);return r.data.id;',result['userId'])
                teams.append(team)
            ctx=await browser.new_context(); contexts.append(ctx)
            page=await ctx.new_page()
            await page.goto('http://localhost:8080/auth',wait_until='domcontentloaded')
            ok=await db(page,'const r=await s.auth.signInWithPassword(a);return !r.error;',{'email':email,'password':password})
            assert ok, 'Test account sign-in'
            await page.goto('http://localhost:8080/dashboard',wait_until='domcontentloaded')
            return page,result['userId']
        try:
            supervisor,supervisor_id=await new_user('supervisor')
            other,other_id=await new_user('supervisor')
            seller,seller_id=await new_user('seller',teams[0])
            image_path=await db(owner,'const r=await s.from("products").select("image_url").not("image_url","is",null).limit(1);if(r.error)throw Error(r.error.message);return r.data[0]?.image_url ?? null;')
            assert image_path, 'An existing product image is required for the revocation check'
            image_data=await seller.evaluate('async (path)=>{const m=await import("/src/lib/product-images.functions.ts");const r=await m.getProductImageUrls({data:{paths:[path]}});return r[path] ?? null;}',image_path)
            assert image_data and image_data.startswith('data:image/'), 'Active member reads product image bytes without a signed link'
            print('PASS product image requires an authorized read')
            product=await db(owner,'const r=await s.from("products").insert(a).select("id").single();if(r.error)throw Error(r.error.message);return r.data.id;',{'name':f'Teste segurança {run}','central_stock':5,'sale_price':10,'unit_cost':4.25})
            products.append(product)
            costs=await rpc(owner,'get_product_costs',{})
            assert not costs['error'] and any(row['product_id']==product and float(row['unit_cost'])==4.25 for row in costs['data']), 'Owner reads product costs'
            denied_costs=await rpc(seller,'get_product_costs',{})
            assert denied_costs['error'], 'Seller cannot use the owner cost reader'
            direct_cost=await db(seller,'const r=await s.from("products").select("unit_cost").eq("id",a);return !!r.error;',product)
            assert direct_cost, 'Seller cannot select product costs directly'
            safe_product=await db(seller,'const r=await s.from("products").select("id, name, sale_price").eq("id",a).single();return r.error?null:r.data;',product)
            assert safe_product and safe_product['sale_price']==10, 'Seller keeps access to safe product fields'
            print('PASS product costs are owner-only')
            r=await rpc(supervisor,'deliver_to_seller',{'p_seller_id':seller_id,'p_items':[{'product_id':product,'quantity':6}]})
            assert r['error'] and 'insuficiente' in r['error'], 'Insufficient central stock must fail'
            print('PASS central stock cannot go negative')
            r=await rpc(supervisor,'deliver_to_seller',{'p_seller_id':seller_id,'p_items':[{'product_id':product,'quantity':3},{'product_id':product,'quantity':3}]})
            assert r['error'], 'Repeated products must not overspend stock'
            amount=await db(owner,'const r=await s.from("products").select("central_stock").eq("id",a).single();return r.data.central_stock;',product)
            assert amount==5, 'Entire failed delivery must roll back'
            print('PASS duplicate delivery is atomic')
            r=await rpc(supervisor,'deliver_to_seller',{'p_seller_id':seller_id,'p_items':[{'product_id':product,'quantity':2}]})
            assert not r['error'],r['error']
            r=await db(seller,'const r=await s.from("profiles").update({team_id:a.team}).eq("id",a.user);return r.error?.message;',{'team':teams[1],'user':seller_id})
            assert r and 'Apenas o dono' in r, 'Seller cannot self-assign team'
            print('PASS membership cannot be self-assigned')
            date=await db(owner,'return new Date().toISOString().slice(0,10);')
            camp={'number':990001,'name':f'Teste segurança {run}','start_date':date,'end_date':date,'supervisor_id':other_id,'status':'ativa'}
            r=await db(supervisor,'const r=await s.from("campaigns").insert(a);return r.error?.message;',camp)
            assert r,'Supervisor cannot create campaign for another supervisor'
            print('PASS supervisor campaign scope')
            missing_due={'p_items':[{'product_id':product,'quantity':1}],'p_payment':'prazo','p_customer':f'Teste segurança {run}'}
            r=await rpc(seller,'register_sale',missing_due)
            assert r['error'] and 'vencimento' in r['error'], 'Credit sale requires a due date'
            partial=await db(owner,'const r=await s.from("sales").select("id").eq("customer_name",a);return r.data;',missing_due['p_customer'])
            assert partial==[], 'Rejected credit sale must not leave a partial sale'
            on_hand=await db(owner,'const r=await s.from("seller_stock").select("quantity").eq("seller_id",a.seller).eq("product_id",a.product).single();return r.data.quantity;',{'seller':seller_id,'product':product})
            assert on_hand==2, 'Rejected credit sale must not decrement stock'
            print('PASS missing due date rejects the whole sale')
            camp['supervisor_id']=supervisor_id
            cid=await db(supervisor,'const r=await s.from("campaigns").insert(a).select("id").single();if(r.error)throw Error(r.error.message);return r.data.id;',camp)
            campaigns.append(cid)
            camp['number']=990002;camp['supervisor_id']=other_id
            cid_other=await db(other,'const r=await s.from("campaigns").insert(a).select("id").single();if(r.error)throw Error(r.error.message);return r.data.id;',camp)
            campaigns.append(cid_other)
            payload={'p_items':[{'product_id':product,'quantity':3}],'p_payment':'prazo','p_customer':f'Teste segurança {run}','p_due_date':date}
            r=await rpc(seller,'register_sale',payload)
            assert r['error'] and 'insuficiente' in r['error'], 'Seller stock must cover sale'
            print('PASS seller stock cannot go negative')
            # A valid PNG uploaded as a private receipt, no real customer data.
            png=base64.b64encode(base64.b64decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/l9sAAAAASUVORK5CYII=')).decode()
            path=f'{seller_id}/{run}.png'
            uploaded=await db(seller,'const bytes=Uint8Array.from(atob(a.png),c=>c.charCodeAt(0)); const r=await s.storage.from("receipts").upload(a.path,new Blob([bytes],{type:"image/png"})); return !r.error;',{'png':png,'path':path})
            assert uploaded,'Private receipt upload'
            payload['p_items'][0]['quantity']=1
            for field in ['p_photo','p_signature']:
                attack=dict(payload)
                attack[field]=f'{other_id}/{run}.png'
                r=await rpc(seller,'register_sale',attack)
                assert r['error'] and 'pertencer' in r['error'], f'Another user receipt path must be rejected in {field}'
                partial=await db(owner,'const r=await s.from("sales").select("id").eq("customer_name",a);return r.data;',payload['p_customer'])
                assert partial==[], 'Rejected receipt reference must not leave a partial sale'
                on_hand=await db(owner,'const r=await s.from("seller_stock").select("quantity").eq("seller_id",a.seller).eq("product_id",a.product).single();return r.data.quantity;',{'seller':seller_id,'product':product})
                assert on_hand==2, 'Rejected receipt reference must not decrement stock'
            print('PASS sales cannot reference another user receipt')
            payload['p_photo']=path
            r=await rpc(seller,'register_sale',payload)
            assert not r['error'],r['error']
            sale_id=r['data']; sales.append(sale_id)
            assigned=await db(owner,'const r=await s.from("sales").select("campaign_id,total,paid_at,due_date,registered_by").eq("id",a).single();return r.data;',sale_id)
            assert assigned['campaign_id']==cid and assigned['total']==10,'Sale belongs to own team, not newest global campaign'
            assert assigned['registered_by']==seller_id,'Sale receipt is bound to its registrar'
            assert assigned['due_date']==date,'Credit sale stores its due date in the same atomic call'
            print('PASS sale campaign belongs to seller team')
            print('PASS credit sale stores its due date atomically')
            r=await rpc(seller,'mark_sale_paid',{'p_sale_id':sale_id,'p_paid':True})
            assert r['error'],'Seller cannot confirm own receivable'
            pending=await db(owner,'const r=await s.from("sales").select("paid_at").eq("id",a).single();return r.data.paid_at;',sale_id)
            assert pending is None,'Unauthorized receipt cannot change balance'
            r=await rpc(other,'mark_sale_paid',{'p_sale_id':sale_id,'p_paid':True})
            assert r['error'],'Other team cannot confirm payment'
            r=await rpc(supervisor,'mark_sale_paid',{'p_sale_id':sale_id,'p_paid':True})
            assert not r['error'],r['error']
            print('PASS only owner or responsible supervisor confirms receipt')
            await owner.goto('http://localhost:8080/vendas',wait_until='domcontentloaded')
            await expect(owner.get_by_text(payload['p_customer'],exact=True)).to_be_visible()
            await owner.get_by_text(payload['p_customer'],exact=True).click()
            await expect(owner.get_by_role('img',name='Foto da ficha da venda',exact=True)).to_be_visible()
            image=await owner.get_by_role('img',name='Foto da ficha da venda',exact=True).evaluate('(e)=>({loaded:e.complete&&e.naturalWidth>0,url:e.src.startsWith("data:image/")})')
            assert image['loaded'] and image['url'],'Private receipt reads back through UI'
            await owner.screenshot(path='/tmp/browser/security/receipt.png')
            denied_link=await db(seller,'const r=await s.storage.from("receipts").createSignedUrl(a,3600);return !!r.error;',path)
            assert denied_link,'Cannot mint shareable receipt capabilities'
            print('PASS receipt visible to owner without signed links')
            attack='<img src=x onerror="window.__auditXss=1">'
            r=await db(seller,'const r=await s.from("profiles").update({full_name:a.name}).eq("id",a.id);return !r.error;',{'name':attack,'id':seller_id})
            assert r
            r=await db(seller,'const r=await s.from("location_pings").insert({seller_id:a,latitude:-9.665,longitude:-35.735});return !r.error;',seller_id)
            assert r
            await owner.goto('http://localhost:8080/mapa',wait_until='domcontentloaded')
            # The real Leaflet markers, including the malicious test profile.
            await expect(owner.locator('.leaflet-marker-icon').first).to_be_visible()
            found=False
            for marker in await owner.locator('.leaflet-marker-icon').all():
                await marker.click(force=True)
                popup=owner.locator('.leaflet-popup-content')
                if await popup.count() and attack in await popup.inner_text():
                    assert await popup.locator('img,script').count()==0
                    assert await owner.evaluate('window.__auditXss ?? 0')==0
                    found=True
                    await owner.screenshot(path='/tmp/browser/security/map.png')
                    break
            assert found,'Attack profile marker must be exercised'
            print('PASS map treats stored names as text')
            await owner.evaluate('async (id)=>{const m=await import("/src/lib/users.functions.ts");await m.removeTeamUser({data:{userId:id}});}',seller_id)
            for table in ['sales','sale_items','movements','seller_stock','location_pings','campaigns','teams','products']:
                count=await db(seller,'const r=await s.from(a).select("*",{count:"exact",head:true});return r.error?0:r.count;',table)
                assert count==0,f'Removed seller cannot read {table}'
                print(f'PASS removed seller denied {table}')
            rejected=await seller.evaluate('async (id)=>{try {const m=await import("/src/lib/receipts.functions.ts");await m.getSaleReceipts({data:{saleId:id}});return false;}catch{return true;}}',sale_id)
            assert rejected,'Removed seller cannot read receipt via server'
            print('PASS removed seller denied receipt bytes')
            removed_image=await seller.evaluate('async (path)=>{try {const m=await import("/src/lib/product-images.functions.ts");const r=await m.getProductImageUrls({data:{paths:[path]}});return r[path] ?? null;}catch{return null;}}',image_path)
            assert removed_image is None, 'Removed seller cannot fetch product image bytes again'
            print('PASS removed seller denied product image bytes')
            await owner.evaluate('async (id)=>{const m=await import("/src/lib/users.functions.ts");await m.removeTeamUser({data:{userId:id}});}',supervisor_id)
            r=await db(supervisor,'const r=await s.from("campaigns").update({name:"unauthorized"}).eq("id",a).select("id");return r.error?0:r.data.length;',cid)
            assert r==0,'Removed supervisor cannot update own campaign'
            print('PASS removed supervisor cannot update campaigns')
            print('ALL SECURITY REGRESSIONS PASSED')
        finally:
            for sid in sales:
                await rpc(owner,'delete_sale',{'p_sale_id':sid})
            for cid in campaigns:
                await db(owner,'await s.from("campaigns").delete().eq("id",a);',cid)
            for pid in products:
                await db(owner,'await s.from("products").delete().eq("id",a);',pid)
            for tid in teams:
                await owner.evaluate('async(id)=>{const m=await import("/src/lib/users.functions.ts");await m.deleteTeam({data:{teamId:id}});}',tid)
            for uid in created:
                await owner.evaluate('async(id)=>{const m=await import("/src/lib/users.functions.ts");await m.removeTeamUser({data:{userId:id}});}',uid)
            print('CLEANUP test users:',','.join(created))
            for c in contexts: await c.close()
            await browser.close()

asyncio.run(main())
