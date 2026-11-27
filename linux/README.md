# Monitor unificado de tokens — Plasma 6

Um widget com abas Codex, Antigravity e Claude, nessa ordem. Codex é a aba inicial.
O painel mostra o símbolo e os percentuais disponíveis do provedor selecionado:
OpenAI, G do Google ou C do Claude. Clique para alternar entre as abas.

Mantém os backends de cada provedor e seus avisos de erro, atualização e renovação.
O Antigravity desktop aberto e autenticado fornece a cota por grupo de modelos,
com o saldo e o horário local de renovação de cada janela. O painel compacto
mostra as janelas de 5 horas e semanal do grupo Gemini. A consulta de cota é
feita a cada 60 segundos, ou ao clicar em **Atualizar**. Uma janela indisponível
aparece como travessão.

As contagens de tokens do CLI são atualizadas a cada 5 segundos. Codex atualiza
a cada 5 segundos e Claude, a cada 30 segundos.

## Instalação e atualização

Baixe o repositório em **Code → Download ZIP**, extraia e execute na pasta `linux`.

```bash
bash instalar.txt
```

O instalador usa o identificador `local.gemini.tokenmonitor` tanto na primeira instalação quanto na atualização. Use `--no-panel` para instalar ou atualizar sem adicionar o widget ao painel.

O widget consulta as sessões locais autenticadas do Codex CLI, do Antigravity desktop e do Claude Code. Cada instalação usa as contas do próprio usuário.

As dependências são KDE Plasma 6, Plasma5Support, Python 3, `kpackagetool6` e `gdbus`. No Debian, instale as dependências pelo gerenciador de pacotes antes de executar o instalador.
