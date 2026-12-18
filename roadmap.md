# Roadmap — BeD Produtos Naturais

Sistema de estoque e vendas porta a porta (dono / supervisor / vendedor).

## Ajustes de cores e textos
- [x] Aplicar a paleta suave solicitada e a nova cor de seleção, sem alterar layout ou funcionalidades.
- [x] Conferir textos e metadados de todas as telas; nenhum mojibake encontrado no código atual.
- [x] Verificar as novas cores na tela de entrada e conferir ausência de erros.

## Pedido atual
- [x] Corrigir mapa, recebimentos, equipes, estoque, campanhas e acesso após remoção.
- [x] Verificar as proteções com contas temporárias de supervisor/vendedor, venda, comprovante e mapa.
- [ ] Aguardar expiração dos links de comprovantes emitidos antes da correção (até uma hora); novos links não são emitidos.
- [x] Ajustar o fundo proporcionalmente, sem faixas vazias.
- [x] Exibir “Desenvolvido por jmarcoslds” abaixo da entrada.
- [x] Verificar fundo e assinatura em celular, tablet e computador (320, 390, 768 e 1280px).
- [x] Confirmar ativação da skill Refatorar Código.
- [x] Ajustar a tela inicial para celulares iOS/Android, tablets e computadores.
- [x] Verificar a tela inicial nos diferentes tamanhos (320–1440px, paisagem e altura reduzida).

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
