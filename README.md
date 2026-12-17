# digen-studio

Skill e comando `/digen` para o Claude Code gerar **imagens e vídeos pelo MCP oficial do Digen** (`agent.digen.ai/en/mcp`) com pedidos simples, sem reexplicar o processo a cada vez.

## Instalar

```powershell
git clone https://github.com/biraribeiros/digen-studio-skill
cd digen-studio-skill
powershell -ExecutionPolicy Bypass -File scripts\install.ps1
```

O script copia a skill para `~/.claude/skills/digen-studio` e o comando para `~/.claude/commands/digen.md`, e instala o MCP `digen-agent` pedindo a sua chave `digen_xxx` em entrada oculta (crie em <https://agent.digen.ai/en?account=api-keys>). Use `-SemMcp` para instalar só a skill e `-Visivel` se a entrada oculta falhar ao colar. Reinicie o Claude Code depois.

Se colar no terminal falhar (ex.: terminal do VS Code), cole a chave em um arquivo de texto no editor, salve e use `-ArquivoChave`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install.ps1 -ArquivoChave C:\caminho\digen_api_key.txt -Escopo user -Forcar -ApagarArquivo
```

O script informa o tamanho da chave lida (sem mostrar o valor) e testa a conexão no final.


Para instalar em um projeto (pasta `.claude` fora do perfil do usuário), use `-Destino`; o MCP então fica registrado só nesse projeto:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install.ps1 -Destino D:\CLAUDE\.claude
```

## Usar

```
/digen setup
/digen imagem um café vazio à noite, luz quente
/digen video anima a imagem SC05, 6 s, câmera lenta para frente
/digen projeto prompt_mestre.md
/digen status
```

## O que a skill sabe

- Geração acontece conversando com o agente do Digen (workflow `skill_agent`): `create_conversation` → `chat` → esperar a tarefa → `get_asset_urls` → baixar com o nome certo.
- Resolução, proporção e duração vão no texto do pedido; a documentação oficial não traz parâmetros de modelo, saldo ou preço. A skill registra "não medido" em vez de inventar.
- Evita cobrança dupla: uma única geração por pedido e nunca reenviar o `chat` se a leitura falhar.
- Confere o resultado de verdade (`ffprobe` + quadros) e mantém um CSV de log por projeto.

## Aviso

Projeto não oficial, sem afiliação com a Digen. Nenhuma chave é armazenada neste repositório.

## Licença

MIT
