---
description: Gera imagem/vídeo pelo MCP do Digen com pedido simples. Ex.: /digen imagem um café vazio à noite | /digen video anima SC05 6s | /digen status
argument-hint: imagem <descrição> | video <cena/arquivo + movimento> | projeto <arquivo.md> | setup | status
---

Carregue a skill `digen-studio` e siga-a à risca.

Pedido do usuário: $ARGUMENTS

Interpretação:
- `setup` ou MCP ausente: rode `claude mcp list`. Se `digen-agent` não estiver, mostre o comando de instalação da skill (chave é do usuário, nunca peça para colar no chat) e pare.
- `imagem <texto>`: 1 imagem, 16:9, uma única geração sem refazer, baixe para `./digen_out/` com nome claro, olhe a imagem e relate custo/resolução reais.
- `video <texto>`: i2v de 6 s, 16:9, sem áudio, a partir da imagem citada; confira com ffprobe e 3 quadros.
- `projeto <arquivo.md>`: leia o prompt/documento mestre indicado e execute a partir da ETAPA 0 (sem gastar crédito antes de listar ferramentas e fazer o teste de 1 imagem).
- `status`: resuma os CSVs de `05_logs` da pasta atual (créditos, tentativas, pendências).
- Sem argumento: pergunte em uma linha o que gerar.

Sem tool de geração, saldo ou preço no MCP: diga "não medido" em vez de estimar.
