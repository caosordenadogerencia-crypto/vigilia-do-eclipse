# Handoff para o Antigravity: mocap do Mixamo no Vigília do Eclipse

## Estado em 19/12/2026
O mocap do Mixamo já está aplicado nos modelos originais (`models/Cha.glb` e `models/Igris.glb`).
Os 6 testes em `tests/` passaram. O `.exe` **não** foi reexportado e ninguém jogou manualmente.

## Onde baixar
- Site: https://www.mixamo.com (login Adobe, feito pelo próprio usuário no Chrome).
- Animations > busque o pacote > Download > **FBX Binary, 30 fps, T-pose, sem keyframe reduction**.
- Cha: *Pro Sword and Shield Pack*. Igris: *Great Sword Pack*.
- O Chrome do usuário salva em `E:\`. Os dois originais estão em
  `E:\Pro Sword and Shield Pack.zip` e `E:\Great Sword Pack.zip`.

## Onde colocar
| O quê | Pasta |
|---|---|
| FBX de animação da Cha | `animations/cha/` |
| FBX de animação do Igris | `animations/igris/` |
| Bibliotecas geradas (não editar à mão) | `animations/mocap/cha.res` e `igris.res` |
| `models/humanoid/` | **deixar vazia** (só o LEIA-ME) |

O FBX do personagem que vem dentro de cada zip (`Afrodite.fbx`, `Paladin J Nordstrom.fbx`) **não** foi usado.
Se algo chamado `Cha_Humanoid` / `Igris_Humanoid` (.glb, .gltf, .tscn) for colocado em `models/humanoid/`,
o jogo troca de visual e usa outro caminho de código.
Não é preciso aplicar o `humanoid_bonemap.tres`: a transferência é feita pelo script abaixo.

## Gerar as animações de novo
Sempre que trocar um FBX ou o mapeamento (na pasta do projeto):

    H:\AndroidBuild\godot\Godot_v4.6.3-stable_win64_console.exe --headless --path . --import
    H:\AndroidBuild\godot\Godot_v4.6.3-stable_win64_console.exe --headless --path . --script res://tools/bake_mocap.gd

- Qual arquivo vira qual golpe: dicionários `CHA` e `IGRIS` em `tools/bake_mocap.gd`
  (o `animations/clip_map.json` só vale para modelos em `models/humanoid/`).
- Duração e instante do impacto: `MOVES` em `scripts/fighter.gd`.
- O impacto do mocap é detectado pelo pico de velocidade da mão direita (`peak_time`).
- Voltar às animações antigas: apagar `animations/mocap/`.

## Código alterado
- `tools/bake_mocap.gd` (novo): conversor.
- `scripts/humanoid_rig.gd`: função `apply_mocap`.
- `scripts/fighter.gd`: modelos originais usam `apply_mocap`; `merge_external_animations` só em modo humanoide.
- `GUIA-ANIMACOES-REAIS.md`: seção no final sobre o estado atual.

## Testes
Rodar cada um de `check`, `duel_test`, `fluid_test`, `motion`, `powers`, `humanoid_pipeline_test`:

    H:\AndroidBuild\godot\Godot_v4.6.3-stable_win64_console.exe --headless --path . --script res://tests/motion.gd

Um `assert` que falha deixa o processo aberto: use um limite de tempo.

## Pendências
- Testar jogando (F5), principalmente `rain` (Cha) e `meteor` (Igris): o pico detectado caiu no começo
  do movimento, então o timing pode parecer estranho.
- Esquivas ainda são as animações antigas (os pacotes não têm esquiva).
- Reexportar o executável.
- Os FBX em `animations/` podem entrar no export e aumentar o tamanho; conferir `export_presets.cfg`.
