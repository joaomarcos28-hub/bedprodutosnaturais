# Roadmap — BeD Produtos Naturais

Sistema de estoque e vendas porta a porta (dono / supervisor / vendedor).

## Ajustes de cores e textos
- [x] Aplicar a paleta suave solicitada e a nova cor de seleção, sem alterar layout ou funcionalidades.
- [x] Conferir textos e metadados de todas as telas; nenhum mojibake encontrado no código atual.
- [x] Verificar as novas cores na tela de entrada e conferir ausência de erros.

## Pedido atual
- [x] Impedir que vendas referenciem comprovantes enviados por outra pessoa.
- [x] Restringir o custo dos produtos ao dono, inclusive nas consultas diretas.
- [x] Eliminar links temporários das fotos de produtos e exigir autorização a cada leitura.
- [x] Testar os três ajustes com contas de equipe temporárias.
- [ ] Aguardar expiração dos antigos links de comprovantes (até uma hora) e fotos de produtos (até seis horas); novos links não são emitidos.

## Infra
- [ ] Ativar Lovable Cloud (banco + auth + storage)
- [ ] Migration: schema completo (produtos, equipes, estoques, vendas, campanhas, histórico, localização) + GRANTs + RLS
- [ ] Tabela de papéis (user_roles) + função has_role

## Auth
- [ ] Tela de login/cadastro (e-mail/senha)
- [ ] Guards por papel (dono, supervisor, vendedor)

## Dono
- [ ] Dashboard geral (estoque, campo, vendas hoje, supervisores, vendedores, campanhas)
- [ ] CRUD de produtos (+ código de barras, custo, venda, estoque)
- [ ] Escanear código de barras pela câmera
- [ ] Entrada/saída de estoque (+/−) com histórico
- [ ] Alerta de estoque baixo
- [ ] Mais vendidos / faturamento
- [ ] Cadastrar supervisores e equipes
- [ ] Histórico de movimentações
- [ ] Rastreio: supervisor → equipe → vendedor → dia → venda → comprovante

## Supervisor
- [ ] Dashboard da equipe (produtos, estoque, valor, vendas do dia)
- [ ] Entrega de estoque ao vendedor (saída central → vendedor)
- [ ] Mapa da equipe (localização em tempo real, com consentimento)
- [ ] Campanhas de 20 dias (dias, vendas por vendedor)

## Vendedor
- [ ] Meu estoque (produtos recebidos)
- [ ] Nova venda (produto, quantidade, pagamento)
- [ ] Comprovante: foto da ficha + assinatura na tela
- [ ] Enviar localização (com consentimento explícito)

## Design
- [ ] Design system natural/verde em src/styles.css
- [ ] Páginas com head() próprio
