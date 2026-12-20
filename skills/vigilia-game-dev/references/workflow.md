# Arquitetura e validação

## Projeto de referência

O projeto Godot em `Vigilia/` contém cenas, código, modelos, animações, áudio, fontes de reconstrução e testes. A entrega 6.3 é o registro de validação mais recente; números de revisões antigas em outros documentos são históricos.

| Área | Ponto de entrada |
|---|---|
| Exploração | scenes/ascent.tscn, scripts/ascent.gd, mountain_world.gd |
| Duelo, câmera | scenes/duel.tscn, scripts/duel.gd, camera_guard.gd |
| Personagem | scenes/fighter.tscn, scripts/fighter.gd |
| Rig, blend e tecido | humanoid_rig.gd, anim_controller.gd, motion_polish.gd, cloth_sim.gd |
| Arte e destruição | paint.gdshader, spectacle.gd, edge.gd, ruins.gd, stage.gd |
| Áudio | audio_bank.gd, sound_stage.gd, audio/ |
| HUD e menu | hud.gd, title.gd, options.gd |
| Conversão | tools/build_models.py, tools/bake_mocap.gd, animations/clip_map.json |

## Continuidade do Vigília

Preserve as proporções, rig, caminhar delicado de Cha, corrida veloz com espada baixa, postura ereta e combate imponente de Igris em uma mão. Preserve os combos leve/forte, E/F, guarda, aparo, esquiva, lock-on, reação à guarda repetida, janela de choque, QTE, subida e portal. Tecido e câmera permanecem ativos na pausa localizada. Os danos e tempos são definidos no código atual. Preserve as opções Ultra/Alto/Web e export Web single-thread.

## Mocap

Os FBX fonte estão em animations/cha e animations/igris. Os recursos já convertidos em animations/mocap permitem jogar imediatamente. Antes de rebake, salve cópia dos .res e confira a lista de clipes. Importe os FBX com Godot 4.6.3. Leia tools/bake_mocap.gd e rode apenas quando alterar animações. Existe o modo `--awaken-only` para modificar o despertar de Igris isoladamente. Em alteração de rig, verifique as trilhas de cada osso, rest pose e correspondência de altura.

## Portões de validação

- Rode o script validate.py. No Vigília 6.3 devem existir 12 testes headless. Falha de assert ou erro de script conta mesmo com saída zero.
- Execute `godot --path Vigilia --script res://tests/capture_review.gd -- /pasta/capturas` e repita com `--rendering-driver opengl3`. Examine contatos, pés, postura, tecidos, materiais e cenário.
- Jogue uma partida, usando controles reais. Procure travamento da câmera nas bordas, clipping, combos interrompidos, hitboxes descoordenadas e vitória/derrota/reinício.
- Use templates de exportação da versão correta. Abra o executável. Sirva o Web por HTTP, confira o menu e uma partida no navegador. Meça FPS representativo na resolução escolhida. Não dependa de SharedArrayBuffer no build Web.
