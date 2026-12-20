# Guia: Animações Reais (Mixamo / Blender / Cascadeur) na Godot 4

O projeto **Vigília do Eclipse** agora está 100% preparado para receber **modelos humanoides com malha contínua** e **animações reais de espada / mocap**, preservando automaticamente:
- o estilo visual desenhado ([painted_humanoid.gdshader](scripts/painted_humanoid.gdshader))
- o `AnimationTree` com `StateMachine` + `BlendSpace2D` ([anim_controller.gd](scripts/anim_controller.gd))
- **Root Motion real** nos golpes e esquivas
- o rastro de espada ([edge.gd](scripts/edge.gd)), *afterimages* e física de tecido ([cloth_sim.gd](scripts/cloth_sim.gd))

---

## Como ativar em 3 passos (sem editar código)

### 1. Coloque o modelo humanoide
Salve o personagem rigado (com esqueleto padrão Mixamo, Blender Rigify ou VRM convertido para `.glb`) em:
- `models/humanoid/Cha_Humanoid.glb` (ou `.tscn`)
- `models/humanoid/Igris_Humanoid.glb` (ou `.tscn`)

> Se a pasta `models/humanoid/` estiver vazia, o jogo usa automaticamente os modelos `models/Cha.glb` e `models/Igris.glb`.

### 2. Coloque as animações reais de espada
Baixe gratuitamente no **Mixamo** (ex: *Pro Sword and Shield Pack* para a Cha e *Great Sword Pack* para o Igris, ou animações feitas no **Cascadeur / Blender**) e jogue os arquivos `.glb`, `.fbx` ou `.res` (`AnimationLibrary`) em:
- `animations/cha/`
- `animations/igris/`

### 3. Retarget automático na Godot 4 (3 cliques)
Ao abrir o projeto na Godot 4.6.3:
1. Clique duas vezes no `.glb`/`.fbx` importado (em `models/humanoid/` ou `animations/`).
2. Na aba **Skeleton3D**, clique em **Retarget → Bone Map** e selecione `res://animations/humanoid_bonemap.tres` (`SkeletonProfileHumanoid`).
3. Clique em **Reimport**.

### Mapeamento de nomes
O arquivo `animations/clip_map.json` já reconhece automaticamente nomes padrão do Mixamo (`Sword And Shield Slash`, `Great Sword Slash`, `Great Sword Run`, `Great Sword High Spin Attack`, etc.). Se usar animações com outros nomes, basta adicionar o nome na lista do golpe correspondente em `animations/clip_map.json`.

---

## Estado atual: mocap aplicado nos modelos originais

A Cha e o Igris continuam com os modelos `models/Cha.glb` e `models/Igris.glb`. Os movimentos dos pacotes
*Pro Sword and Shield* (Cha) e *Great Sword* (Igris) foram transferidos para os esqueletos deles e gravados em
`animations/mocap/*.res`. Esquivas continuam com as animações originais.

Para trocar o arquivo de um golpe, edite `CHA` / `IGRIS` em `tools/bake_mocap.gd` e rode:

    H:\AndroidBuild\godot\Godot_v4.6.3-stable_win64_console.exe --headless --path . --script res://tools/bake_mocap.gd

Para voltar às animações antigas, apague a pasta `animations/mocap/`.
