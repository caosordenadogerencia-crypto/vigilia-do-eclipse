# Instalação em agentes

Clone o repositório privado usando uma conta autorizada. Abra o diretório raiz no agente e use o prompt "Leia skills/vigilia-game-dev/SKILL.md e execute o fluxo". Esse modo independe da descoberta automática de skills.

Para descoberta automática, copie a pasta inteira `skills/vigilia-game-dev` ao diretório de skills suportado na sua instalação.

| Ambiente | Local no projeto |
|---|---|
| Claude Code | .claude/skills/vigilia-game-dev/ |
| Codex | .agents/skills/vigilia-game-dev/ |
| Antigravity | .agent/skills/vigilia-game-dev/ (confira a convenção da versão instalada; se diferente, use o caminho configurado ou o prompt direto) |

No PowerShell, a partir da raiz, por exemplo:

```powershell
New-Item -ItemType Directory -Force .claude/skills,.agents/skills,.agent/skills
Copy-Item skills/vigilia-game-dev .claude/skills/ -Recurse
Copy-Item skills/vigilia-game-dev .agents/skills/ -Recurse
Copy-Item skills/vigilia-game-dev .agent/skills/ -Recurse
```

No agente, carregue a skill e mantenha o projeto de referência acessível. A pasta da skill inclui as instruções e o validador; modelos, áudio e código estão em Vigilia. Para uma nova produção, copie só a arquitetura e os recursos que tenha direito de reutilizar. O fluxo usa Python 3 e Godot 4.6.3; não há dependência de API de IA para jogar ou executar os testes.
