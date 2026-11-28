import { Instagram, MessageCircle } from "lucide-react";

export function DevCredit({ className = "", showSignature = false }: { className?: string; showSignature?: boolean }) {
  const btn =
    "flex h-11 w-11 shrink-0 items-center justify-center rounded-full border border-border bg-card/90 text-primary transition-colors hover:bg-primary hover:text-primary-foreground";
  return (
    <footer className={`flex flex-col items-center justify-center gap-3 py-3 ${className}`}>
      {showSignature && <p className="text-center text-base text-foreground">Desenvolvido por <a href="https://www.instagram.com/jmarcoslds" target="_blank" rel="noopener noreferrer" className="font-bold text-primary underline-offset-4 hover:underline">jmarcoslds</a></p>}
      <div className="flex items-center justify-center gap-3">
      <a href="https://wa.me/5582982346886" target="_blank" rel="noopener noreferrer" aria-label="WhatsApp do desenvolvedor jmarcoslds" title="Desenvolvido por jmarcoslds" className={btn}>
        <MessageCircle className="h-4 w-4" />
      </a>
      <a href="https://www.instagram.com/jmarcoslds" target="_blank" rel="noopener noreferrer" aria-label="Instagram do desenvolvedor jmarcoslds" title="Desenvolvido por jmarcoslds" className={btn}>
        <Instagram className="h-4 w-4" />
      </a>
      </div>
    </footer>
  );
}
