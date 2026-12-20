# Ferramentas e conhecimentos do fluxo

O Vigília foi evoluído por Codex, Antigravity e Gemini. Esta skill consolida as técnicas observáveis no projeto e nos handoffs. Não pressupõe que todos os ambientes tenham os mesmos plugins ou contas.

| Finalidade | Ferramenta ou técnica efetivamente registrada |
|---|---|
| Motor, gameplay, cenas e shaders | Godot 4.6.3, GDScript, CLI Godot |
| Malha e skinning | Python 3 + NumPy, geração glTF/GLB em tools/build_models.py |
| Captura e retarget | FBX Mixamo, mapa de clipes, tools/bake_mocap.gd, AnimationTree |
| Arte | Pranchas do usuário, texturas e modelos contidos em Vigilia |
| Áudio | Bibliotecas locais, AudioStreamRandomizer, síntese e script ElevenLabs |
| Referências de combate | Análise de vídeos / YouTube e observação de timing, sem pressupor acesso ao vídeo; vidIQ foi considerado, opção sem custo escolhida pelo usuário |
| Verificação | Testes GDScript headless, captura GPU Godot, Chrome WebGL2 |
| Empacotamento | Exports Windows/Web do Godot, Python ZIP, Git/GitHub CLI |
| Skill de distribuição | skill-creator do Codex, estrutura SKILL.md |

Não há registro completo das skills instaladas ou invocadas nas sessões anteriores de Antigravity e Gemini. Esta é uma consolidação funcional dos arquivos disponíveis, não uma cópia indiscriminada do catálogo local de skills.

## Dependências opcionais

- Blender ou Cascadeur podem ajudar a editar malha ou animações, se disponíveis. O gerador de modelos atual utiliza Python, não Blender.
- ImageGen pode ajudar a produzir nova arte quando disponível e autorizado. Use desenhos originais.
- A geração ElevenLabs depende de ELEVENLABS_API_KEY; nunca grave chave em código ou Git. Use áudio já incluído quando não houver autorização para gasto.
- A obtenção de motion capture requer acesso a recursos licenciados. Não confunda retarget e ajuste de timing com nova gravação física.
- Para referência em vídeo use apenas fontes acessíveis e respeite a escolha de custo do usuário. Se somente metadados estiverem disponíveis, não afirme ter analisado quadros.
