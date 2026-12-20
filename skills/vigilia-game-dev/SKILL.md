---
name: vigilia-game-dev
description: Desenvolve e evolui jogos 3D de combate em terceira pessoa na Godot 4 com GDScript, desde o protótipo jogável até o polimento de animação, boss, efeitos, áudio, cenário e exportação PC/Web. Use para continuar Vigília do Eclipse ou reproduzir seu fluxo em outro jogo com recursos originais.
---

# Desenvolvimento de jogos de ação 3D

Localize o `project.godot` e confirme se a tarefa é evoluir o jogo atual ou iniciar outro. Para Vigília, use a versão presente no repositório; leia `Vigilia/ENTREGA-ASTRA-63.md` e `Vigilia/HANDOFF-ASTRA.md`. Para um jogo novo, use Vigília como projeto de referência e construa personagens, cenários e identidade próprios.

## Fluxo

1. Defina controles, câmera, sensação de combate, silhuetas, arena e orçamento de desempenho. Analise arte frontal, lateral e traseira; registre as características que precisam ser inventadas. Comece com um duelo jogável mesmo que as malhas sejam provisórias.
2. Separe locomotor e estado de combate, AnimationTree, câmera, HUD, VFX, áudio e gerador de cenário. Configure vida, derrota, vitória e reinício antes do polimento. Use os mesmos parâmetros para telegraph, hitbox e tempo do dano.
3. Prepare malha e esqueleto com GLB; preserve nomes de ossos e pontos de arma durante a substituição de modelo. Converta mocap licenciado, alinhe rest poses e defina loops, aceleração e recuperação. Inspecione mãos e pés quadro a quadro. Verifique movimento na exploração e combate.
4. Refine o combate por antecipação, contato, recuperação, pausa localizada, defesa, esquiva, reação e variedade de ataque do boss. Meça a resposta em ações reais. Use partículas, trilha e som sincronizados ao evento de impacto.
5. Integre visual NPR, cenário, câmera, áudio e interface. Faça o mundo reagir a golpes com limites de partículas/destroços. Preserve legibilidade de telegraphs, contraste e silhuetas. Use MultiMesh para objetos repetidos e opções de qualidade para PC/Web.
6. Execute a versão importada, rode os testes, revise capturas em GPU e verifique builds. Registre resultados reais, falhas e limitações. Atualize o handoff e entregue os arquivos que o usuário pediu.

## Referências

- [Arquitetura e invariantes](references/workflow.md) para escolher scripts e testes, ajustar animações e preservar comportamento.
- [Ferramentas e procedência](references/tools.md) para arte, mocap, áudio, GPU e reprodução do fluxo sem dependência de um agente específico.
- [Instalação](references/installation.md) para carregar a skill em outro ambiente.
- `scripts/validate.py` executa importação, testes headless, e opcionalmente exporta Windows e Web. Passe o caminho real do Godot e do projeto. A captura visual permanece necessária quando a tarefa altera animação ou aparência.

Preserve alterações existentes e recursos do usuário. Faça alterações incrementais. Nunca apresente uma captura procedimental como nova gravação mocap, nem afirme desempenho ou compatibilidade de plataforma sem medir.
