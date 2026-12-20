# Vigília do Eclipse | Godot 4.6.3

Protótipo de combate 3D em terceira pessoa, com montanha explorável, duelo, IA, animações retargetadas, efeitos de impacto, áudio adaptativo e cenário destrutível. Versão 6.3 Astra.

![Despertar](preview/Despertar.png)

## Jogar e editar

- Em **Releases**, baixe Vigilia.exe para Windows ou Vigilia-itch-web.zip para hospedagem HTML.
- Clone este repositório e importe `Vigilia/project.godot` na Godot 4.6.3. Pressione F5.
- Escolha Iniciar jornada ou Duelo direto. Consulte [controles](Vigilia/LEIA-ME.md) e [entrega atual](Vigilia/ENTREGA-ASTRA-63.md).
- Os valores e comandos legados dos handoffs descrevem versões anteriores. Priorize a implementação atual e a entrega 6.3.

## Skill para Claude Code, Antigravity e Codex

O [SKILL.md](skills/vigilia-game-dev/SKILL.md) é o ponto de entrada de um fluxo reutilizável de criação e evolução de jogos 3D. O projeto completo serve como referência concreta. O [guia de instalação](skills/vigilia-game-dev/references/installation.md) explica como carregar a skill no agente escolhido.

Exemplo de prompt após instalação e abertura do repositório:

> Use vigilia-game-dev. Crie um novo duelo de ação 3D com personagens e arte originais, reaproveitando a arquitetura, as técnicas de animação e os testes do Vigília. Mantenha o desempenho adequado à GTX 1650.

Para continuar este jogo:

> Use vigilia-game-dev. Leia a entrega 6.3, confira a versão atual e refine o combate. Valide os testes, o visual na GPU e os exports.

## Validação reproduzível

Na raiz do repositório, com Python 3 e Godot 4.6.3 instalados:

```bash
python skills/vigilia-game-dev/scripts/validate.py --godot /caminho/para/godot --project Vigilia
```

Use `--export` para gerar Windows e Web (requer templates oficiais de exportação da mesma versão). Use `--output dist` para escolher a pasta. Os FBX brutos, modelo, ferramentas e áudio fazem parte desta cópia privada para continuidade do trabalho.

## Procedência e reutilização

As imagens de referência foram fornecidas pelo autor do projeto. Há animações Mixamo e áudios de terceiros ou sintetizados. O projeto contém representações de personagens conhecidos. Antes de distribuir esses recursos ou publicar um jogo derivado, confirme direitos e condições aplicáveis. Para criar um novo jogo, a skill orienta o uso de personagens, modelos, áudio e animações próprios ou licenciados. Nenhuma licença aberta sobre os recursos é concedida por este repositório.
