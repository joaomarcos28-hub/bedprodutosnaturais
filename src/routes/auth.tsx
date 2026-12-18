import bgAsset from "@/assets/bd-logo-fundo.jpg.asset.json";
import { createFileRoute, useNavigate } from "@tanstack/react-router";
import { useEffect, useState } from "react";
import { supabase } from "@/integrations/supabase/client";
import { useSession } from "@/lib/auth";
import { ADMIN_EMAIL } from "@/lib/admin";
import { Button, Input, Label } from "@/components/ui";
import { DevCredit } from "@/components/DevCredit";
import { ArrowRight, Instagram, Leaf, Phone } from "lucide-react";
import { toast } from "sonner";

export const Route = createFileRoute("/auth")({
  head: () => ({
    meta: [
      { title: "Entrar — B&D Produtos Naturais" },
      { name: "description", content: "Acesse o sistema de estoque e vendas da B&D Produtos Naturais." },
      { property: "og:title", content: "Entrar — B&D Produtos Naturais" },
      { property: "og:description", content: "Acesse o sistema de estoque e vendas da B&D Produtos Naturais." },
      { property: "og:type", content: "website" },
      { property: "og:image", content: bgAsset.url },
      { name: "twitter:image", content: bgAsset.url },
      { name: "twitter:card", content: "summary_large_image" },
    ],
  }),
  component: AuthPage,
});

function AuthPage() {
  const [loginId, setLoginId] = useState("");
  const [password, setPassword] = useState("");
  const [busy, setBusy] = useState(false);
  const [teamMode, setTeamMode] = useState(false);
  const navigate = useNavigate();
  const { data: session } = useSession();

  useEffect(() => {
    if (session) void navigate({ to: "/dashboard", replace: true });
  }, [session, navigate]);

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    setBusy(true);
    try {
      const inputVal = teamMode ? loginId.trim() : "";
      let targetEmail = inputVal;
      
      if (!inputVal.includes("@")) {
        if (inputVal.toLowerCase() === "admin" || inputVal === "") {
          targetEmail = ADMIN_EMAIL;
        } else {
          targetEmail = `${inputVal.toLowerCase().replace(/\s+/g, "_")}@bdnaturais.com`;
        }
      }

      const { error } = await supabase.auth.signInWithPassword({
        email: targetEmail,
        password,
      });
      if (error) {
        toast.error("Usuário ou senha incorretos.");
        return;
      }
      navigate({ to: "/dashboard" });
    } catch {
      toast.error("Não foi possível entrar agora. Tente novamente.");
    } finally {
      setBusy(false);
    }
  }

  return (
    <main className="auth-screen relative isolate flex flex-col bg-secondary">
      <img src={bgAsset.url} alt="" aria-hidden="true" className="auth-background pointer-events-none absolute inset-0 -z-20 h-full w-full object-cover" />
      <div className="pointer-events-none absolute inset-0 -z-10 bg-[linear-gradient(180deg,rgba(32,72,52,0.28),rgba(247,245,239,0.62))]" />
      <div className="my-auto mx-auto grid w-full max-w-6xl min-w-0 gap-6 md:gap-10 lg:grid-cols-[1fr_26rem] lg:items-center lg:gap-16">
      <header className="min-w-0 text-center lg:text-left">
        <div className="flex items-center justify-center gap-3 lg:justify-start">
          <span className="hidden h-12 w-12 shrink-0 items-center justify-center rounded-xl bg-primary text-primary-foreground shadow-soft lg:flex">
            <Leaf className="h-6 w-6" />
          </span>
          <div>
            <h1 className="font-display text-4xl font-bold leading-none tracking-normal bg-linear-to-br from-primary to-primary-glow bg-clip-text text-transparent lg:text-6xl">B&D</h1>
            <p className="mt-2 text-base font-semibold text-primary/85">Produtos Naturais</p>
          </div>
        </div>
        <div className="mt-4 flex flex-wrap justify-center gap-2 lg:mt-6 lg:justify-start">
          <a href="https://wa.me/5582994003591" target="_blank" rel="noreferrer" className="group inline-flex min-h-11 items-center gap-2 rounded-lg bg-card/90 px-3 py-2 text-base font-semibold text-foreground shadow-soft transition hover:bg-primary hover:text-primary-foreground">
            <span className="flex h-6 w-6 items-center justify-center rounded-full bg-primary text-primary-foreground group-hover:bg-primary-foreground group-hover:text-primary"><Phone className="h-3.5 w-3.5" /></span>
            (82) 99400-3591
          </a>
          <a href="https://instagram.com/bdprodutos" target="_blank" rel="noreferrer" className="group inline-flex min-h-11 items-center gap-2 rounded-lg bg-card/90 px-3 py-2 text-base font-semibold text-foreground shadow-soft transition hover:bg-primary hover:text-primary-foreground">
            <span className="flex h-6 w-6 items-center justify-center rounded-full bg-primary text-primary-foreground group-hover:bg-primary-foreground group-hover:text-primary"><Instagram className="h-3.5 w-3.5" /></span>
            @bdprodutos
          </a>
        </div>
      </header>

      <section aria-labelledby="access-title" className="relative mx-auto w-full min-w-0 max-w-md rounded-2xl border border-primary/10 bg-card/96 p-5 shadow-elegant backdrop-blur-md sm:p-8">
        <div className="mb-6 text-center">
          <h2 id="access-title" className="font-display text-2xl font-semibold tracking-normal text-foreground">{teamMode ? "Acesso da equipe" : "Acesso do dono"}</h2>
        </div>

            <form onSubmit={handleSubmit} className="space-y-4">
              {teamMode && (
                <div className="space-y-1.5">
                  <Label htmlFor="login" className="text-base">E-mail</Label>
                  <Input id="login" className="h-12 !text-base" type="text" inputMode="email" autoCapitalize="none" spellCheck={false} value={loginId} onChange={(e) => setLoginId(e.target.value)} required autoComplete="username" placeholder="Seu e-mail de acesso" />
                </div>
              )}
              <div className="space-y-1.5">
                <Label htmlFor="password" className="text-base">Senha</Label>
                <Input id="password" className="h-12 !text-base" type="password" value={password} onChange={(e) => setPassword(e.target.value)} required autoComplete="current-password" placeholder="Sua senha de acesso" />
              </div>
              <Button type="submit" className="h-12 w-full text-base text-[oklch(0.18_0.025_155)]" disabled={busy}>
                {busy ? "Entrando…" : "Entrar"}
                {!busy && <ArrowRight className="h-4 w-4" aria-hidden="true" />}
              </Button>
              <Button variant="ghost" type="button" onClick={() => { setTeamMode((v) => !v); setLoginId(""); setPassword(""); }} className="h-auto min-h-12 w-full whitespace-normal px-2 py-3 text-base leading-snug text-primary">
                {teamMode ? "Voltar para o acesso do dono" : "Sou supervisor ou vendedor"}
              </Button>
            </form>
      </section>
      </div>
      <DevCredit showSignature className="mt-6 shrink-0 lg:mt-10" />
    </main>
  );
}
