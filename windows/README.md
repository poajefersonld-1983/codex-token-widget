# Monitor de tokens para Windows 11

O monitor mostra os limites do **Codex** e do **Gemini no Antigravity** em dois indicadores ao lado da área de ícones da barra de tarefas. Clique em um indicador para abrir a aba correspondente. No painel, as abas mostram o saldo e os horários de renovação disponíveis.

## Instalação

Instale o Node.js e o Codex CLI (`npm install -g @openai/codex`). Extraia o ZIP do repositório, abra o Windows PowerShell na pasta `windows` e execute.

```powershell
& ([Management.Automation.Language.Parser]::ParseFile((Resolve-Path .\install.txt).Path, [ref]$null, [ref]$null).GetScriptBlock())
```

O instalador cria o atalho **Codex Token Monitor** na área de trabalho. Se o monitor estiver aberto, use **Sair** no menu do botão direito antes de instalar a atualização.

## Codex

Abra a aba **Codex**, clique em **Entrar com ChatGPT** e conclua o login no navegador. A sessão é exclusiva do monitor e usa o cofre de credenciais do Windows. As preferências ficam em `%LOCALAPPDATA%\CodexTokenMonitor\profile`. As consultas automáticas acontecem a cada 15 segundos após a consulta anterior.

## Gemini

Entre na sua conta no Antigravity CLI (`agy`). Na configuração `statusLine.command` do CLI, use `node` seguido do caminho completo, entre aspas, para `%LOCALAPPDATA%\CodexTokenMonitor\google-quota-hook.txt`. Expanda `%LOCALAPPDATA%` para o caminho real ao salvar o comando. Se já usa um comando de status, preserve-o ao integrar o hook.

Reabra o Antigravity CLI para carregar a configuração e clique em **Atualizar** na aba Gemini. O hook salva apenas o horário da captura e os dados de cota do Gemini. O monitor tenta atualizar a cada dois minutos quando o `agy` está disponível.

## Remoção

Use **Remover credenciais** na aba Codex e **Sair** no menu do indicador. Remova o comando do hook da configuração do Antigravity, o atalho e a pasta `%LOCALAPPDATA%\CodexTokenMonitor`.

## Validação

Na pasta `windows`, execute `node --test .\backend.test.txt`. Para testar a interface com dados de exemplo, use o Windows PowerShell.

```powershell
& ([Management.Automation.Language.Parser]::ParseFile((Resolve-Path .\monitor.txt).Path, [ref]$null, [ref]$null).GetScriptBlock()) -SmokeTest
```

O teste de interface usa dados de exemplo. As cotas reais dependem das contas autenticadas.

Para gerar o ZIP de distribuição, execute na raiz do repositório.

```powershell
& ([Management.Automation.Language.Parser]::ParseFile((Resolve-Path .\tools\build_windows_package.txt).Path, [ref]$null, [ref]$null).GetScriptBlock())
```

O arquivo é gerado em `dist\Codex-Token-Monitor-Windows.zip`.
