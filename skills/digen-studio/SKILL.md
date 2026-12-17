---
name: digen-studio
description: Gera imagens e vídeos pelo MCP oficial do Digen (digen-agent) com pedidos simples ("faz uma imagem de…", "anima essa imagem 6s"). Cuida de conexão, conversa, espera da tarefa, download com nome certo, log de créditos e checagem de resolução com ffprobe. Use sempre que o usuário pedir imagem, vídeo, cena, personagem ou cenário via Digen.
---

# Digen Studio (MCP oficial)

Fonte: agent.digen.ai/en/mcp e /en/docs/* (lido em 2026-12-17) + medições reais de uso (nov–dez/2026).

## 1. Conexão (fazer uma vez)

MCP remoto, **não está instalado por padrão**. Verificar com `claude mcp list`; se `digen-agent` não aparecer, o usuário roda (a chave `digen_xxx` é criada em https://agent.digen.ai/en?account=api-keys, vale 90 dias; nunca digitar nem gravar a chave por ele):

```powershell
claude mcp add --transport http --scope user digen-agent https://api.digen.ai/v2/gateway/agent/openapi/mcp --header "Authorization: Bearer digen_COLE_A_CHAVE_AQUI"
```

Depois reiniciar a sessão do Claude Code. As ferramentas aparecem como `mcp__digen-agent__*` (ou `mcp__digen__*`). Se não existirem: **parar e avisar**, não trocar de método sozinho.
Alternativa antiga: MCP stdio `digen-mcp` (`npm i -g digen-cli`, `digen login`; erro "token outdated" → `digen login` de novo e reiniciar).
401/403 = chave inválida/sem escopo openapi. 429 = espaçar chamadas.

## 2. Fato central: não há ferramenta "gerar imagem/vídeo"

O MCP tem 56 ferramentas, mas geração é feita **conversando com o agente** (workflow `skill_agent`). Não existe parâmetro documentado de modelo, resolução, proporção ou duração: eles vão **no texto do pedido**. Não existe ferramenta de saldo nem de preço.

Ferramentas úteis: `list_workflows`, `create_conversation` (arg `workflow`="skill_agent"), `chat` (`conversation_id`, `blocks`, `workflow` opcional), `get_chat_events` (`task_id`, `after_sequence`), `get_task`, `list_active_tasks`, `cancel_task`, `get_conversation_messages`, `create_upload_url` + `register_uploaded_asset` (subir imagem de referência), `get_asset_status`, `get_asset_urls` (URL assinada para baixar).
Schemas exatos: ler com `tools/list` / schema da ferramenta no início; não chutar nomes de campos. Bloco de texto confirmado: `{"type":"text","content":"..."}`. O formato do bloco de imagem de referência NÃO é documentado: descobrir pelo schema de `chat` ou pelo evento de upload; se não achar, anexar a referência pelo upload e descrever no texto, e registrar a limitação.

## 3. Fluxo de uma geração

1. **Etapa 0, 1ª vez da sessão:** `list_workflows`; 1 teste barato (1 imagem de texto). Registrar o que existe/não existe (saldo? preço? download direto?).
2. `create_conversation` (workflow `skill_agent`). Reaproveitar a conversa para manter consistência (2º shot na mesma conversa reaproveita referências e sai mais barato).
3. `chat` com **um único pedido, "uma única geração, sem refazer nem corrigir"** (o agente às vezes regenera sozinho e cobra 2–5x). Descrever no prompt, por extenso, o rosto/roupa canônicos de cada personagem, além de anexar a referência.
4. `chat` só enfileira e devolve `task_id`. **Nunca reenviar o chat se a leitura falhar** (cobra de novo). Esperar com `get_task`/`get_chat_events(task_id, after_sequence)` até `done`, espaçando as consultas.
5. Ler a mensagem final → ids de asset → `get_asset_urls` → baixar com `curl.exe -L -o <arquivo>` direto para a pasta do projeto, **já com o nome final** (`SC01_img_v01.png`, `SC01.mp4`). O download é com a URL assinada (outro host, ex. wasabi); não mandar o Bearer para ele.
6. **Olhar o resultado de verdade:** imagem = abrir e conferir; vídeo = `ffprobe` (largura×altura, duração, codec, áudio) e 3 quadros com `ffmpeg` (início/meio/fim). Nunca chamar de 1080p/4K sem ffprobe.

## 4. Custos e limites conhecidos (medidos pelo usuário)

- Imagem só de texto ≈ 1 crédito (720×1280). Imagem com referência ≈ 15; com regeração do agente 30.
- Vídeo 5 s 9:16 ≈ 25 créditos (+1 da imagem de referência); saída real 480×864, h264+aac. Em testes pelo navegador o máximo foi 864×480 e um pedido de 1080p foi rebaixado em silêncio. **Registrar sempre resolução pedida × real.**
- Saldo: não há ferramenta MCP. Só REST `GET /v2/gateway/agent/openapi/v1/conversations/usage` (créditos por conversa). Se precisar de saldo antes/depois, avisar que é "não medido" ou usar esse endpoint **somente se o usuário autorizar usar REST**.
- Confirmar custo estimado com o usuário se o lote for grande, a menos que ele já tenha dispensado a aprovação.

## 5. Pedidos simples (o que o usuário vai dizer)

| Pedido | O que fazer |
|---|---|
| "imagem de X" | 1 imagem, 16:9 por padrão, salva em `./digen_out/` com nome por data/slug |
| "imagem da cena 5" | usar o prompt da cena no documento mestre do projeto, se houver |
| "anima a SC05 6s" | i2v: imagem aprovada como 1º quadro, prompt de movimento (uma ação + um movimento de câmera), sem áudio |
| "personagem X / cenário Y" | ficha/retrato, salvar em `01_personagens` / `02_cenarios` |
| "refaz a SC05" | contar 1 correção (máx. 2 por cena; depois registrar pendente) |
| "status / gasto" | ler `05_logs/*.csv` e somar créditos |

Resolução/proporção/duração entram no texto do pedido ("16:9, 2560×1440", "6 segundos, 16:9, sem áudio, primeiro quadro = imagem anexa"). Se o resultado vier diferente, registrar o real.

## 6. Log obrigatório (um CSV por projeto, uma linha por chamada)

`timestamp_iso, etapa, cena, ferramenta_mcp, modelo, resolucao_pedida, resolucao_real, duracao_s, creditos_estimados, saldo_antes, saldo_depois, tentativa_n, resultado(ok/falha/reprovado), motivo, tempo_resposta_s, intervencao_humana(sim/não)`

Campos não medidos = "não medido". Nunca inventar número.

## 7. Regras

- Só ferramentas do MCP oficial: sem engenharia reversa, sem contornar limites/login.
- MCP ausente, sem geração, pedindo autenticação ou com mudança de comportamento: **parar e pedir orientação**.
- Não publicar nem compartilhar nada; entrega = arquivos privados. Não comprar/assinar/excluir. Não digitar senhas nem expor a chave.
- Para texto na imagem (placas, cédulas): conferir legibilidade; refazer dentro do limite.
