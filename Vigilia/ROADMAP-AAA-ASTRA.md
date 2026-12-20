.
# Roadmap AAA para o 6.3 Astra — Vigília do Eclipse

> **Objetivo:** levar **Vigília do Eclipse** do estado atual (já sólido, 4K nativo + Web/itch.io, 11/11 testes passando) para um acabamento **AAA de ação/anime** (nível *Phantom Blade Zero* / *Sekiro* / *Solo Leveling*), **sem quebrar absolutamente nada do que já foi aprovado**.

---

## 0. Baseline Atual Verificado (19/12/2026)

- **Projeto:** `H:\Vigilia\Vigilia` (Godot 4.6.3, GDScript, Vulkan Forward+ Desktop / WebGL2 `gl_compatibility` Web).
- **Builds prontos:** `H:\Vigilia\Vigilia.exe` (Windows 4K HiDPI) e `H:\Vigilia\Vigilia-itch-web.zip` (WebGL2 itch.io sem `SharedArrayBuffer`).
- **O que JÁ está aprovado e NÃO pode regredir:**
  - Subida contemplativa da Montanha Chinesa (`scenes/ascent.tscn`) com música `Templo aberto`, Carpa Espiritual com pulso ecoante, cachoeira e transição pelo portal.
  - Duelo na Arena do Templo (`scenes/duel.tscn`) com música `Arena Igris`, Forward+ (ACES, HDR Bloom, SSAO, SSIL, Volumetric Fog, ouro metálico PBR no pátio Yin-Yang) e fallback WebGL2 automático.
  - **Cha Hae-In:** caminhada delicada/catwalk sem mancar, idle imponente, corrida 3,5× com clones dourados de raio (sem linha saindo do quadril), esquiva relâmpago com 5–6 clones elétricos (`Espaço`), combo básico 6 golpes (`J`), combo forte 3 níveis com **shader de raios reais** (`K`, sem cilindro azul), poderes `E`/`F`, Aura Dourada automática em 50% de vida colada ao corpo (sem escudo), vida 450.
  - **Igris:** idle e caminhada eretos/majestosos (sem parecer agachado), combos rápidos estilo Solo Leveling (`sweep`/`slide` → `igris_slash2` → `igris_slash3`), cortes rasgando o ar no lugar do meteoro, cutscene de despertar em 50% de vida com **olhos de energia vermelha tipo fogo** (sem bolas vermelhas) + aura carmesim colada ao corpo + rugido monstruoso ElevenLabs com eco, e habilidade especial **Corte Gigante + QTE `[Q]`** (1 chance, erro = morte + destruição do cenário, primeiro disparo em `6 s` e cooldown `13,5 s`), vida 1650.
  - **Testes:** 11/11 passando (`ascent_test`, `check`, `combo6_test`, `duel_test`, `fluid_test`, `humanoid_pipeline_test`, `motion`, `one_hand`, `powers`, `sound_test`, `upgrade_test`).

---

## 1. Prioridade P0 — O Maior Salto Visual e de "Game Feel" para AAA

### 1.1 Evoluir `scripts/paint.gdshader` para Cel/NPR PBR Híbrido
- **Diagnóstico atual:** `paint.gdshader` usa `render_mode unshaded`, o que preserva bem a arte desenhada, mas impede que Cha e Igris recebam **sombras projetadas do templo**, **reflexos metálicos na armadura carmesim/ouro** e **luz real dos raios e lanternas**.
- **O que implementar:**
  1. Migrar para iluminação customizada via `light()` shader (Cel/NPR estilo *Guilty Gear Strive* / *Genshin* / *Granblue Relink*): banda principal de sombra suave (`smoothstep`) + recebimento real de `ATTENUATION` (sombras das árvores/pilares e luz das lanternas/raios!).
  2. Adicionar **máscara especular metálica** derivada das coordenadas do atlas: armadura carmesim do Igris e detalhes dourados da Cha ganham brilho metálico nítido ao girar na luz, enquanto cabelo/pele/tecido continuam foscos e desenhados.
  3. Manter `aura_power` e `aura_tint` funcionando exatamente como hoje (aura colada ao corpo).
  4. **Critério de aprovação:** testar em **Vulkan Forward+ E `--rendering-driver opengl3`** (WebGL2) garantindo zero escurecimento excessivo ou estouro de branco.

### 1.2 Hitstop Assimétrico & Câmera Cinematográfica de Combate (`scripts/duel.gd`)
- **Diagnóstico atual:** `freeze` congela `_physics_process` inteiro (inclusive partículas, câmera e tecido), e a câmera só usa `lerp_angle` + `shake` simples.
- **O que implementar:**
  1. **Hitstop local (nível *Sekiro* / *God of War*):** congelar o `dt` apenas de `hero` e `enemy` por `35–95 ms` no instante do impacto enquanto câmera, partículas, faíscas, raios e física de tecido continuam vivos!
  2. **Dynamic Combat Framing:**
     - Afastar suavemente a câmera (`+1.2 m`) quando Igris prepara golpes largos (`eclipse`, `meteor`, `smash`) para dar leitura perfeita.
     - Breve *zoom-in* + inclinação (*dutch angle* `2°–4°`) no golpe final `light6`, `heavy3`, `phantom` e `parry` perfeito.
  3. **Colisão real de câmera (SpringArm / Raycast):** tanto em `duel.gd` quanto em `ascent.gd`, evitar que a câmera atravesse muros, lanternas ou paredes rochosas nas bordas.

### 1.3 Cutscene do Igris com Animação Própria de Despertar (`great sword power up.fbx`)
- **Diagnóstico atual:** nos `2,65 s` da cutscene de Fase II (`duel.gd`), Igris fica em `idle` desacelerado.
- **O que implementar:**
  - Já existe **`animations/igris/great sword power up.fbx`** na pasta local!
  - Mapear `"awaken": ["great sword power up"]` em `tools/bake_mocap.gd`, adicionar `"awaken"` em `anim_controller.gd`, e disparar `enemy.start("awaken")` na cutscene de 50% de vida — Igris ergue a montante, explode a aura carmesim e ruge em sincronia exata com `igris_roar`!

---

## 2. Prioridade P1 — Combate, IA e Fluidez de Movimento Nível AAA

### 2.1 IA Reativa de Boss AAA para o Igris (`scripts/fighter.gd`)
- **Diagnóstico atual:** padrão relativamente previsível (`count % 2 == 0` guarda, `count % 3 == 0` smash) e sem resposta tática a spam do jogador.
- **O que implementar:**
  1. **Leitura de pressão (Anti-spam):** se Cha conectar 3+ golpes leves seguidos na guarda, Igris executa um **contra-passo lateral + corte rápido** ou **empurrão com quebra de distância**.
  2. **Espada vs Espada (Weapon Clash):** quando Cha e Igris entram na janela de impacto simultaneamente a curta distância, disparar **choque de lâminas** (faísca branca-dourada intensa, som metálico agudo `parry`, recuo simétrico curto e zero dano nos dois).
  3. **Variação no QTE `[Q]`:** randomizar o cooldown entre `12.0` e `15.0 s` e alternar 2 ângulos cinematográficos do Corte Gigante (diagonal ascendente e corte horizontal rasgando o horizonte).

### 2.2 Polimento de Transições Corporais & Colisão de Tecido
- **Pivot / Derrapagem de 180° (`scripts/motion_polish.gd` + `scripts/fighter.gd`):** quando Cha inverte bruscamente a direção correndo a `3,5×`, aplicar `0.18 s` de inclinação de derrapagem + poeira + faíscas douradas nos pés em vez de virar instantaneamente.
- **Anti-clipping no tecido (`scripts/cloth_sim.gd`):** limitar a flexão frontal dos ossos `TrainL/R` do casaco da Cha e da capa do Igris usando a direção das coxas (`ThighL`/`ThighR`) para evitar que o pano atravesse as pernas em giros rápidos (`light6`, `eclipse`) e esquivas laterais.
- **Micro-expressão de punho na caminhada da Cha:** manter a ponta da espada da Cha levemente baixa e fluida ao lado do corpo durante `walk` para harmonizar ainda mais com a caminhada sofisticada recém-aprovada.

---

## 3. Prioridade P2 — Atmosfera AAA, Performance 4K/Web e UI/UX

### 3.1 UI/UX Nível Jogo Comercial (`scripts/hud.gd` + Nova Tela Título)
- **Menu Inicial Cinematográfico:** abrir sobre a câmera panorâmica viva da Montanha ao Pôr do Sol com opções:
  - *Iniciar Jornada (Montanha → Templo)*
  - *Duelo Direto (Arena Igris)*
  - *Configurações:* Resolução (**4K / 1080p / 720p**), Qualidade Gráfica (**Ultra / Alto / Web-Leve**), Sensibilidade do Mouse, Volumes separados (**Música / Efeitos / Vozes**).
- **Barras de Vida AAA (estilo *Sekiro* / *Elden Ring*):**
  - Adicionar **barra de dano atrasada** (faixa clara/dourada que drena suavemente `0.45 s` após o golpe, mostrando exatamente quanto dano cada combo causou) + micro-tremor da barra ao receber impacto.
  - Ícone discreto de recarga visual (preenchimento radial nos losangos `E` e `F`) e aviso sutil do estado de **Aura Dourada** e **Postura** prestes a quebrar.

### 3.2 Otimização de Draw Calls & Detalhes da Montanha (`scripts/mountain_world.gd`)
- **Performance 4K na GTX 1650 + 60 FPS no WebGL2 (itch.io):**
  - Agrupar lanternas, balaústres e pedras decorativas repetidas em `MultiMeshInstance3D` (reduz draw calls drasticamente na Web).
  - Na Montanha, acender gradualmente o brilho das lanternas da escadaria conforme Cha se aproxima, e fazer a Carpa Espiritual mergulhar mais perto do caminho quando o jogador aperta `Q`.
- **Resolução Dinâmica / FSR2 (opcional no Desktop):** adicionar opção no menu de **FSR 2.2 (Quality / Balanced)** no `Viewport` para manter **90 FPS cravados em 4K** na GTX 1650 sem perda perceptível de nitidez.

---

## 4. Prioridade P3 — Áudio Dinâmico & Mixagem Cinematográfica (`scripts/sound_stage.gd`)

1. **Ducking automático da música (`Arena Igris`):** abaixar `-5 dB` suavemente durante a cutscene de despertar do Igris, durante a janela do QTE `[Q]` e no `parry` perfeito, retornando com impacto logo após.
2. **Crossfade musical:** fade-out suave de `Templo aberto` (1,0 s) ao atravessar o portal e entrada crescente de `Arena Igris` no início do duelo.
3. **Passos por superfície:** diferenciar som de escadaria de pedra ecoante na montanha vs mármore polido do pátio no duelo.

---

## 5. Invariantes Invioláveis (NÃO QUEBRE ISSO!)

Antes de qualquer alteração, respeite rigorosamente:
1. **Skinning Godot 4.6 (`scripts/fighter.gd`):** NUNCA remover `mi.skeleton = mi.get_path_to(rig)` em `change_skin()` — sem isso Cha e Igris congelam em A-pose na GPU.
2. **Compatibilidade Web / itch.io:** toda melhoria gráfica em `stage.gd`, `mountain_world.gd` ou shaders **DEVE** respeitar `OS.has_feature("web")` / `gl_compatibility` (nunca depender apenas de SSAO/SSIL/Volumetric Fog ou `SharedArrayBuffer` no build Web).
3. **Vozes limpas:** manter apenas `audio/voice/cha_light` e `audio/voice/igris_roar` (não recolocar vozes falando nomes de habilidades ou gemidos de dano).
4. **Caminhada e Idles aprovados (`scripts/motion_polish.gd`):** preservar a caminhada simétrica/delicada da Cha (`base_half = 0.044`, `walk_lift = 0.068`), a postura ereta do Igris (nunca recolocar `heavy_dip` agachado), `imposing_idle()` e `free_arm()` (`one_hand.gd` exige >20 cm entre os punhos do Igris).
5. **Clones de corrida e esquiva:** manter clones 3D de raio (`lightning_clone.gdshader`) sem linhas saindo do quadril na corrida.
6. **Contrato dos 11 testes:** danos de `MOVES`, `hp` relativo a `maximum` (`450 / 1650`), `models/humanoid/` vazia, e `export_presets.cfg` excluindo `tests/*,tools/*,animations/cha/*,animations/igris/*`.

---

## 6. Comandos de Verificação Obrigatórios Antes de Entregar (PowerShell 5.1)

```powershell
$godot = "H:\AndroidBuild\godot\Godot_v4.6.3-stable_win64_console.exe"
$proj  = "H:\Vigilia\Vigilia"

# 1. Todos os 11 testes (exigir FAILED=0 e zero SCRIPT ERROR / Assertion failed)
$tests = Get-ChildItem "$proj\tests\*.gd" | Where-Object { $_.Name -notlike "capture_*" } | Sort-Object Name
$failed = 0
foreach ($t in $tests) {
  $out = & $godot --headless --fixed-fps 60 --quit-after 2200 --path $proj --script "res://tests/$($t.Name)" 2>&1
  if ($LASTEXITCODE -ne 0 -or ($out -match "Assertion failed|SCRIPT ERROR")) { Write-Host "FAIL $($t.Name)"; $failed++ } else { Write-Host "PASS $($t.Name)" }
}
Write-Host "FAILED=$failed / $($tests.Count)"

# 2. Validacao visual REAL na GPU (Vulkan Forward+ E OpenGL3/WebGL2)
& $godot --windowed --resolution 1280x720 --path $proj --script res://tests/capture_review.gd
& $godot --windowed --resolution 1280x720 --rendering-driver opengl3 --path $proj --script res://tests/capture_review.gd

# 3. Export Windows 4K + Web (itch.io)
& $godot --headless --path $proj --export-release "Windows" "../Vigilia.exe"
& $godot --headless --path $proj --export-release "Web" "../Vigilia-Web/index.html"
Compress-Archive -Path "H:\Vigilia\Vigilia-Web\*" -DestinationPath "H:\Vigilia\Vigilia-itch-web.zip" -Force
```
