import { createServerFn } from "@tanstack/react-start";
import { z } from "zod";
import { requireSupabaseAuth } from "@/integrations/supabase/auth-middleware";

/** Return image bytes only after the caller can read the sale through RLS. */
export const getSaleReceipts = createServerFn({ method: "POST" })
  .middleware([requireSupabaseAuth])
  .inputValidator((input) => z.object({ saleId: z.string().uuid() }).parse(input))
  .handler(async ({ data, context }) => {
    const { data: sale, error } = await context.supabase
      .from("sales")
      .select("photo_url, signature_url")
      .eq("id", data.saleId)
      .maybeSingle();
    if (error || !sale) throw new Error("Comprovante indisponível ou acesso negado.");

    const { supabaseAdmin } = await import("@/integrations/supabase/client.server");
    async function readImage(path: string | null): Promise<string | null> {
      if (!path) return null;
      // Only stored object paths, never caller URLs or external fetches.
      if (path.includes("://") || path.startsWith("/") || path.split("/").includes("..")) {
        throw new Error("Caminho de comprovante inválido.");
      }
      const { data: blob, error: downloadError } = await supabaseAdmin.storage.from("receipts").download(path);
      if (downloadError || !blob) throw new Error("Não foi possível abrir o comprovante.");
      if (!["image/jpeg", "image/png", "image/webp"].includes(blob.type)) throw new Error("Formato de comprovante inválido.");
      const bytes = new Uint8Array(await blob.arrayBuffer());
      let binary = "";
      for (let offset = 0; offset < bytes.length; offset += 8192) {
        binary += String.fromCharCode(...bytes.subarray(offset, offset + 8192));
      }
      return `data:${blob.type};base64,${btoa(binary)}`;
    }
    const [photo, signature] = await Promise.all([readImage(sale.photo_url), readImage(sale.signature_url)]);
    return { photo, signature };
  });