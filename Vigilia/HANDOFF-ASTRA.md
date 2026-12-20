# Manual de Continuidade para o GPT Astra — Vigília do Eclipse

> [Versão 6.3 Astra, validação e limites](./ENTREGA-ASTRA-63.md)

> **Roadmap AAA atualizado:** veja também [ROADMAP-AAA-ASTRA.md](./ROADMAP-AAA-ASTRA.md) com o plano priorizado (P0 → P3) para elevar o jogo ao padrão AAA mantendo 4K + Web/itch.io e os 11 testes passando.

> **Objetivo deste manual:** permitir que o GPT Astra continue refinando **Vigília do Eclipse** (combate, animações anime, shaders, cenário da montanha, áudio e polimento geral) **sem quebrar nada do que já foi construído e validado**.

---

## 1. Estado Atual Verificado (Baseline 100% Funcional)

- **Projeto Godot:** `H:\Vigilia\Vigilia` (Godot **4.6.3-stable**).
- **Executável Windows atualizado:** `H:\Vigilia\Vigilia.exe` (exportado com `EXPORT_EXIT=0`).
- **Motor Gráfico:** Vulkan **Forward+** (`renderer/rendering_method="forward_plus"`), MSAA 2x, TAA, sombras direcionais/posicionais 4096px. Hardware testado: **NVIDIA GeForce GTX 1650 + 23,8 GB RAM**.
- **Cena inicial (`project.godot`):** `res://scenes/ascent.tscn` (Subida Contemplativa da Montanha Chinesa ao Pôr do Sol -> atravessar o Portal do Cume ou apertar `Enter` entra em `res://scenes/duel.tscn`; no duelo, apertar `M` retorna à montanha).
- **Animações reais + estilo anime ativas e verificadas visualmente na GPU:**
  - Mocap Mixamo convertido e refinado com timing sakuga/anime em `animations/mocap/cha.res` (39 clipes) e `animations/mocap/igris.res` (29 clipes, incluindo `igris_slash2`, `igris_slash3` e `meteor` convertido em golpe de corte aéreo).
  - **Cha Hae-In — Combo básico de 6 golpes (`J` / clique esquerdo):** `light` -> `light2` -> `finish` -> `light4` -> `light5` -> `light6` (+ `dash_slash` contextual + `phantom` Corte Fantasma).
  - **Cha Hae-In — Combo forte de 3 níveis com Shader de Raios reais (`K` / clique direito, `lightning_strike.gdshader`):**
    - `heavy` (**Raio I**, dano `34 + 10*focus`): coluna de shader de raios dourado-elétricos + 2 raios 3D + anel de descarga (zero cilindro azul sólido).
    - `heavy2` (**Raio II**, dano `46`): 2 camadas de shader de raios + 4 raios 3D ramificados + onda dupla.
    - `heavy3` (**Raio III**, dano `62`): tempestade de 3 camadas de shader de raios + 8 raios 3D + 3 ondas de choque + aberração cromática.
  - **Cha Hae-In — Esquiva Relâmpago (`Espaço` / `dodge`, `lightning_clone.gdshader`):** dash ultra-rápido (`0.33s`, velocidade `16.4`) que deixa 5–6 clones 3D eletrificados com veias de raio ligados por arcos elétricos.
  - **Igris (estilo Solo Leveling):** golpes de espada ~1.75× mais rápidos (`sweep`, `smash`, `slide`, `eclipse`), combos encadeados velozes (`slide`/`sweep` -> `igris_slash2` -> `igris_slash3` com pós-imagens carmesim) e **meteoro substituído** por **Dash Carmesim + Cortes de Espada Rasgando o Ar** (`air_slash.gdshader`, ação interna `"meteor"` preservada para compatibilidade com `tests/powers.gd`).
  - **Física real de tecido 4-ossos:** casaco dividido da Cha (29 ossos) e capa/pluma do Igris (33 ossos) com molas + inércia (`scripts/cloth_sim.gd`) + ondulação de seda no shader (`scripts/paint.gdshader`).
  - **Pacotes de Combate, VFX e Áudio:** Motion Warping, barra de Postura/Stagger no Igris, cancelamento instantâneo para guarda/aparo, pós-imagens 3D (`spawn_afterimage`), Screen Shockwave + Aberração Cromática (`scripts/screen_fx.gd`), Shield Shatter, `AudioStreamRandomizer` (`scripts/audio_bank.gd`) com variações Foley em `audio/shatter/`.
- **Testes automatizados:** **9/9 passando (`TOTAL_FAILED=0`)** e **12 quadros reais na GPU Vulkan inspecionados sem nenhum A-pose**.

---

## 2. Ferramentas e Comandos Essenciais (Windows PowerShell 5.1)

> **Atenção:** o terminal do Windows é **PowerShell 5.1** — use `;` (nunca `&&` ou `||`).

```powershell
$godot = "H:\AndroidBuild\godot\Godot_v4.6.3-stable_win64_console.exe"
$proj  = "H:\Vigilia\Vigilia"
```

### 2.1 Rodar os 9 testes automatizados (obrigatório após qualquer mudança)
```powershell
$tests = @(
  "check.gd",
  "duel_test.gd",
  "powers.gd",
  "motion.gd",
  "fluid_test.gd",
  "humanoid_pipeline_test.gd",
  "upgrade_test.gd",
  "ascent_test.gd",
  "combo6_test.gd"
)
$failed = 0
foreach ($t in $tests) {
  Write-Host "=== $t ==="
  & $godot --headless --path $proj --script "res://tests/$t"
  if ($LASTEXITCODE -ne 0) { Write-Host "FAIL $t EXIT=$LASTEXITCODE"; $failed++ }
}
Write-Host "TOTAL_FAILED=$failed"
```
> Um `assert` que falha pode segurar o processo aberto em headless; use timeout ao rodar scripts individuais.

### 2.2 Capturar screenshots REAIS na GPU Vulkan (verificação visual obrigatória)
- **Duelo + Combos + Raio I–III + Igris + Corrida na Montanha (12 quadros):**
  ```powershell
  & $godot --path $proj --script res://tests/capture_review.gd -- "H:\Vigilia\review_check"
  ```
- **Cenário da Montanha em múltiplos ângulos (`capture_ascent.gd`):**
  ```powershell
  & $godot --path $proj --script res://tests/capture_ascent.gd -- "H:\Vigilia\ascent_check"
  ```

### 2.3 Recompilar animações Mixamo (`cha.res` / `igris.res`)
Sempre que adicionar/trocar `.fbx` em `animations/cha/` ou `animations/igris/`, ou ajustar `anime_refine()` / mapeamentos em `tools/bake_mocap.gd`:
```powershell
& $godot --headless --path $proj --import
& $godot --headless --path $proj --script res://tools/bake_mocap.gd
```

### 2.4 Reexportar `Vigilia.exe`
```powershell
& $godot --headless --path $proj --export-release "Windows" "../Vigilia.exe"
Write-Host "EXPORT_EXIT=$LASTEXITCODE"
Get-Item H:\Vigilia\Vigilia.exe | Select-Object FullName, Length, LastWriteTime
```

---

## 3. Mapa da Arquitetura do Projeto

| Caminho | Responsabilidade |
|---|---|
| `scenes/ascent.tscn` + `scripts/ascent.gd` | Cena inicial: caminhada/corrida da Cha pela escadaria da montanha chinesa até o portal do templo (`Enter` entra direto; `C` alterna câmera panorâmica; `Q` chama pulso da Carpa). |
| `scripts/mountain_world.gd` | Gerador procedural do cenário da montanha: picos kársticos, escadas/pontes esculpidas com colisão, cachoeira animada, pavilhões no penhasco, pinheiros/cerejeiras com folhas caindo, pôr do sol e Carpa Espiritual gigante com pulso luminoso + eco sonoro. |
| `scenes/duel.tscn` + `scripts/duel.gd` | Arena do Templo (Duelo Cha vs Igris), câmera dinâmica, hitstop, screen shake, integração com `spectacle.gd`, `screen_fx.gd` e `hud.gd`. Tecla `M` volta para `ascent.tscn`. |
| `scenes/fighter.tscn` + `scripts/fighter.gd` | Lógica completa de Cha e Igris: `MOVES`, combos 6 leves / 3 fortes, Motion Warping, barra de Postura/Stagger, guarda/aparo/cancelamento, IA do Igris, vínculo de skinning e chamada ao `anim_controller.gd` + `cloth_sim.gd`. |
| `scripts/anim_controller.gd` | Controlador `AnimationTree` (`AnimationNodeBlendTree` + `AnimationNodeTransition` + `BlendSpace2D`) com crossfade suave entre qualquer estado. |
| `scripts/cloth_sim.gd` | Simulação spring/inércia em tempo real dos 4 ossos do casaco da Cha, capa/pluma do Igris e inclinação corporal de curva. |
| `scripts/humanoid_rig.gd` | Aplica `animations/mocap/cha.res` e `igris.res` nos modelos originais (`apply_mocap`) e mantém suporte opcional ao pipeline humanoide (`models/humanoid/`). |
| `scripts/spectacle.gd` + `scripts/edge.gd` + `scripts/ruins.gd` | VFX 3D de combate: trilhas Catmull-Rom de espada, pós-imagens 3D (`spawn_afterimage`), 3 níveis crescentes de Raio, Shield Shatter, pilares de energia, corte solar, chuva de espadas, meteoro e destruição do pátio. |
| `scripts/screen_fx.gd` + `scripts/screen_fx.gdshader` | Pós-processamento de tela: onda de choque radial (shockwave) e aberração cromática em impactos fortes/quebra de postura. |
| `scripts/hud.gd` | HUD estilizado: vida, foco (3 losangos), barra de postura do Igris, indicador de combo/quebra de postura e controles. |
| `scripts/audio_bank.gd` + `audio/shatter/` | `AudioStreamRandomizer` com pitch/volume variados e 4 amostras Foley `.ogg` para quebra de guarda/postura. |
| `tools/bake_mocap.gd` | Converte FBX do Mixamo (`animations/cha/` e `animations/igris/`) para o esqueleto de `Cha.glb` / `Igris.glb`, aplica curva temporal sakuga e refinamento aditivo de poses anime (`anime_refine`), gravando `animations/mocap/*.res`. |
| `tools/build_models.py` | Gera `models/Cha.glb` (29 ossos) e `models/Igris.glb` (33 ossos) a partir das pranchas `tools/Cha.jpeg` e `tools/Igris.jpeg`. |
| `scripts/*.gdshader` | Shaders do estilo desenhado (`paint.gdshader`), combate (`lightning_strike`, `lightning_clone`, `air_slash`, `edge`, `energy_cone`, `ghost`, `screen_fx`, `fire`, `halo`, `dust`, `danger`, `court`, `stone`, `spirit`, `vapor`) e montanha Forward+ (`sunset_sky`, `mountain_rock`, `carved_stone`, `waterfall`, `foliage_wind`, `koi_pulse`, `sonar_ring`, `mist_plume`). |

---

## 4. Regras Invioláveis — NÃO QUEBRE ISSO!

### Regra 1: NUNCA remova o vínculo explícito de `skeleton` em `scripts/fighter.gd` (Causa do Bug do "Poste" / A-Pose)
No Godot 4.6, ao importar `models/Cha.glb` e `models/Igris.glb`, o `MeshInstance3D` fica com `skeleton = NodePath("")` (vazio), o que faz `mi.get_skin_reference()` retornar `null` — os ossos do `Skeleton3D` animam, mas a malha congela em A-pose na GPU e `bake_mesh_from_current_skeleton_pose()` falha.

Em `scripts/fighter.gd` (`change_skin()`), **MANTENHA SEMPRE**:
```gdscript
if rig:
    for geo in model.find_children("*", "MeshInstance3D", true, false):
        var mi := geo as MeshInstance3D
        if mi and mi.skin and mi.get_node_or_null(mi.skeleton) != rig:
            mi.skeleton = mi.get_path_to(rig)
```
Se criar qualquer outra cena que instancie `Cha.glb` ou `Igris.glb` diretamente (sem usar `scenes/fighter.tscn`), aplique essa mesma linha obrigatoriamente.

### Regra 2: Cuidados com `scripts/anim_controller.gd` (`AnimationTree`)
- **NÃO** remova `tree.root_node = tree.get_path_to(target_root)` — sem isso o `AnimationTree` não encontra os tracks `Skeleton3D:*`.
- **NÃO** troque `AnimationNodeTransition` por `AnimationNodeStateMachine` sem criar transições entre todos os 25+ estados (isso travava estados em `travel()`).
- Mantenha `trans.allow_transition_to_self = true` e o parâmetro `action_serial` em `step_humanoid()` para permitir re-disparo imediato de ataques repetidos (ex.: `light` -> `light` ou `dodge` -> `dodge`).
- Mantenha `loco_bs.max_space = Vector2(1.2, 2.2)` (o ponto de `run` fica em `Vector2(0.0, 2.0)`; se `max_space.y` voltar para `1.2`, a corrida nunca mistura 100%).

### Regra 3: Deixe `models/humanoid/` VAZIA (apenas `LEIA-ME.txt`)
Se qualquer arquivo `Cha_Humanoid.glb/.gltf/.tscn` ou `Igris_Humanoid.*` for colocado em `models/humanoid/`, `fighter.gd` ativa `humanoid_mode = true` e troca os modelos desenhados originais (`Cha.glb`/`Igris.glb` + `paint.gdshader`). O usuário quer **manter o estilo visual desenhado atual**.

### Regra 4: Contrato de danos e golpes (`MOVES` em `scripts/fighter.gd`)
Os 9 testes validam estes valores exatos (alterar sem atualizar o teste correspondente fará a suíte falhar):
- Combo leve (`J`): `light` (13), `light2` (15), `finish` (23), `light4` (16), `light5` (20), `light6` (30).
- Combo forte (`K`): `heavy` (`34 + charged*10`), `heavy2` (46), `heavy3` (62).
- Especiais / Contextuais: `dash_slash` (18), `phantom` (28), `solar` (26), `rain` (58).
- Igris: `sweep` (19), `igris_slash2` (18), `igris_slash3` (24), `smash` (35), `slide` (24), `eclipse` (31), `meteor` (32 — visualmente Dash Carmesim + Cortes Rasgando o Ar, mantendo nome interno `"meteor"` e `mark` para `tests/powers.gd`).
- O `heavy` consome `focus` (`charged = focus; focus = 0`) — preservado para `Ruptura celeste` (3 cargas).

### Regra 5: Tipagem estrita do GDScript 4.6
Godot 4.6 trata inferência de `Variant` como erro de script em vários contextos:
- Evite `var x := dict[k]`, `var x := arr[i]` (em arrays não tipados) e `var x := floor(...)`.
- Use tipagem explícita (`var x: float = ...`, `var s: String = ...`, `floorf(...)`).

### Regra 6: Export limpo em `export_presets.cfg`
Os FBX crus em `animations/cha/` e `animations/igris/` são grandes e **não** devem ir para o `.exe` (o jogo lê apenas `animations/mocap/cha.res` e `igris.res`). Mantenha em `export_presets.cfg`:
```ini
exclude_filter="tests/*,tools/*,animations/cha/*,animations/igris/*"
```

### Regra 7: Não quebrar o cenário da montanha (`scripts/mountain_world.gd`)
- Mantenha `_clear_corridor` (limpa rochas ao longo da escadaria/ponte) e `clear_path = true` no pico de sustentação do templo ao fundo — isso impede rochas cortando a escada ou o portal.
- Mantenha o estilo visual refinado em `Forward+` (não rebaixe `project.godot` para `gl_compatibility` no desktop, pois os shaders da montanha/céu/cachoeira/TAA/4K shadows dependem de `forward_plus`).
- Mantenha o anel de sonar da Carpa fino (`inner_radius` alto e shader translúcido) para não virar um disco branco opaco.

### Regra 8: Se alterar `tools/build_models.py`
Se precisar regenerar `Cha.glb` ou `Igris.glb`, preserve as cadeias de 4 ossos de tecido (`Train/Mid/Hem/HemTip`, `TrainL/MidL/HemL/TipL`, `TrainR/MidR/HemR/TipR`, `Plume/PlumeMid/PlumeLow/PlumeTip`) usadas por `cloth_sim.gd` e, após rodar o Python, rode sempre `--import` + `bake_mocap.gd`.

---

## 5. Checklist Obrigatório Antes de Entregar Qualquer Refinamento

1. **Testes automatizados:** rodar os 9 scripts em `tests/` -> exigir `TOTAL_FAILED=0` e **zero** linhas `SCRIPT ERROR` / `ERROR`.
2. **Inspeção visual REAL na GPU (nunca confiar apenas em `--headless`!):**
   - Rodar `capture_review.gd` (e `capture_ascent.gd` se mexeu na montanha) **sem `--headless`**.
   - Abrir e conferir os PNGs: confirmar que Cha e Igris têm membros/tronco/espada/casaco em movimento real (zero A-pose), que os VFX não estouram para branco puro escondendo os personagens, e que não há rochas atravessando escadas ou câmera.
3. **Export:** rodar `--export-release "Windows" "../Vigilia.exe"` e confirmar `EXPORT_EXIT=0` + timestamp atualizado de `H:\Vigilia\Vigilia.exe`.
4. **Honestidade técnica:** o usuário valoriza autocrítica rigorosa — se algo ainda parecer rígido ou abaixo do padrão esperado, corrija antes de declarar pronto.

---

## 6. Próximos Refinamentos Recomendados (Backlog Seguro)

Sugestões de alto impacto visual/jogabilidade para o GPT Astra atacar com segurança:
1. **Ajuste fino golpe-a-golpe em `tools/bake_mocap.gd` (`anime_refine()`):** calibrar ainda mais ângulos de punho/espada, inclinação de tronco e follow-through individualmente para `light4`, `light5`, `light6`, `heavy2`, `heavy3` e `dodge_*`, sempre validando quadro a quadro com `capture_review.gd`.
2. **Câmera cinematográfica de clímax (`scripts/duel.gd`):** leve zoom-in + câmera baixa dinâmica nos impactos de `light6`, `heavy3` e `phantom` (respeitando o controle do jogador logo após o hitstop).
3. **Áudio Foley completo (`scripts/audio_bank.gd` + `audio/`):** adicionar bancos `.ogg` reais (CC0/Sonniss/PSFX) para cortes de espada (`slash`), choques de metal (`parry`/`block`), trovões em 3 intensidades para Raio I/II/III e passos em pedra na montanha (`ascent.gd`).
4. **Polimento cinematográfico da Montanha (`scripts/mountain_world.gd` / `ascent.gd`):** adicionar marcos visuais sutis (lanternas acendendo à medida que Cha sobe, pássaros/nuvens distantes no vale dourado, variação de som dos passos nas escadas) e áudio ambiente contínuo mais rico.
5. **Mais variedade na IA do Igris (`scripts/fighter.gd`):** telegrafia visual mais marcante antes do `slide` e `eclipse`, além de reação de recuperação após `POSTURA QUEBRADA`.
