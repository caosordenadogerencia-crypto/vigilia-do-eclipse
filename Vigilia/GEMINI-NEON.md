# Vigília do Eclipse • Continuidade para Gemini Neon

O jogo em uso é H:/Vigilia/Vigilia/project.godot. Godot 4.6.3, GDScript, Vulkan Forward+, Windows x64, GTX 1650. O executável fica um nível acima. Preserve o projeto e as animações do duelo. A versão anterior está em H:/Vigilia/Backups/Passos-1944.

## Corrida e tecido

- Cha usa fast run do acervo local. tools/bake_mocap.gd converte as capturas em animations/mocap/cha.res e igris.res. Os FBX estão na instalação local. O ZIP inclui as bibliotecas convertidas. Para modificar apenas a pose final, não é necessário refazer a conversão.
- scripts/fighter.gd chama scripts/motion_polish.gd nas duas cenas. update controla passada, quadril, joelho e o pé de apoio. sprint_pose é aplicado depois da inclinação do tronco e direciona a mão direita com base no eixo negativo Z da lâmina. X positivo aponta para a direita, Z positivo para trás. Preserve a saída curta dessa pose para não alterar o contato dos ataques.
- scripts/cloth_sim.gd calcula o atraso das cadeias central, esquerda, direita e pluma. scripts/paint.gdshader acrescenta ondulação localizada no tecido pelas coordenadas do atlas. Essas aproximações não simulam colisão completa de tecido. Confira curva fechada, esquiva lateral, giro de Igris e transição de corrida a ataque.
- scripts/mountain_world.gd gera os degraus e calcula tread_height. _build_lower_valley acrescenta a vista abaixo da base, sem piso de colisão. scripts/ascent.gd limita a saída inferior, interrompe a física de deslocamento durante a transição e intensifica a luz do portal. Verifique também o atalho Enter, inclusive durante a abertura.

## Validação e entrega

Abra o projeto e pressione F5. Gire a câmera 180 graus no início e confira a descida. Use W e Shift, solte Shift, mude de direção e suba até o portal. Observe a ponta da espada, os dois lados da capa e os pés. No duelo teste os dois combos e a guarda. O braço esquerdo de Igris deve ficar livre. Use M para voltar à montanha.

Com a Godot disponível como godot, na raiz do projeto, execute

~~~text
godot --headless --import
godot --headless --fixed-fps 60 --quit-after 2200 --script res://tests/ascent_test.gd
godot --headless --fixed-fps 60 --quit-after 2200 --script res://tests/one_hand.gd
godot --headless --fixed-fps 60 --quit-after 2200 --script res://tests/motion.gd
godot --headless --fixed-fps 60 --quit-after 2200 --script res://tests/combo6_test.gd
~~~

Rode também os demais scripts de teste. Confira o texto dos logs, pois erros de asserção podem passar com código de saída zero. Exporte pelo preset Windows para uma pasta de teste, abra a cópia, preserve a versão anterior e só então atualize o executável principal.
