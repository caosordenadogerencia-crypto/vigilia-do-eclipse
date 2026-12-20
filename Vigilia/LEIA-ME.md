# Vigília do Eclipse

**Cha Hae-In contra Igris • Protótipo 3D para Windows x64 • Godot 4.6.3 • GDScript**

## Corrida e portal

A corrida de Cha usa a captura fast run com a espada baixa na subida e na arena. Na base, gire a câmera para ver o vale cenográfico. A entrada no topo é automática. Consulte GEMINI-NEON.md para os detalhes técnicos desta revisão.

## Comece aqui

1. Para jogar, abra o executável **Vigilia.exe**. O arquivo já contém os recursos. Não é necessário instalar a Godot para jogar.
2. Para editar, abra o gerenciador de projetos da Godot 4.6.3, escolha **Importar**, selecione **Vigilia/project.godot** e aguarde a importação dos GLBs. Se recebeu o ZIP, extraia-o primeiro.
3. Abra o projeto e pressione **F5**. O jogo começa na montanha. Siga a escadaria ou pressione Enter para ir ao duelo. Ao chegar, mova-se ou ataque para começar. A arena e o elenco são criados ao executar a cena, então o editor pode mostrar apenas o nó raiz.
4. Para encontrar os manequins do primeiro protótipo, pressione **V** em jogo ou marque **Simple Models** na raiz de `scenes/duel.tscn`. A tecla V volta aos modelos das pranchas.

## Controles

| Tecla | Ação |
|---|---|
| Enter na subida | Ir direto ao templo |
| C e Q na subida | Alternar panorama e chamar a carpa |
| M no duelo | Voltar à montanha |
| F6 | Ligar ou desligar o ambiente |
| F7 e F8 | Diminuir ou aumentar o volume do jogo. A pausa mostra os níveis. Os ajustes duram até fechar o jogo |
| W A S D | Movimento relativo à câmera |
| Shift segurado | Corrida |
| Mouse | Altura da câmera e, em modo livre, giro horizontal |
| Q ou clique da roda | Ativar ou soltar a trava em Igris. A luta começa com a mira travada |
| Espaço | Esquivar na direção do movimento. Sem direção, recuar |
| G | Mantenha para andar em guarda. Pressione pouco antes do contato para aparar |
| E | Corte solar em linha, com recarga de 5 s |
| F | Chuva de espadas no ponto marcado, com custo de duas cargas e recarga de 7 s |
| Clique esquerdo ou J | Golpe leve. Até seis cortes. Após aparo, esquiva perfeita ou quebra de postura, use J para o Corte Fantasma |
| Clique direito ou K | Até três ataques fortes em sequência. O golpe consome as cargas disponíveis |
| Esc ou P | Pausar, liberar o mouse e continuar |
| F10 durante a pausa | Sair do jogo |
| F11 | Alternar tela cheia |
| R | Reiniciar o duelo, inclusive após vitória ou derrota |

## Aprenda o duelo

**Primeira tentativa.** Aproxime-se até Igris levantar a espada. O setor laranja marca a varredura. O vermelho indica uma pancada mais estreita. Saia do setor ou esquive quando o contorno luminoso chegar à borda. A coroa do aviso acima do elmo acompanha a preparação do golpe.

**Esquiva perfeita.** A barra turquesa mostra a recarga. A proteção dura 0,30 s. Se evitar o golpe nos primeiros 0,19 s, a ação desacelera, a recuperação encurta e Cha ganha uma carga. Depois do impacto de um corte, é possível cancelar parte da recuperação com a esquiva.

**Guarda e aparo.** Segure G e circule com A ou D. A guarda frontal reduz a varredura de 19 para 5 de dano. Um toque em G nos 0,16 s antes da varredura ou pancada interrompe Igris, preserva toda a vida e dá uma carga. O intervalo entre tentativas de aparo é de 0,51 s. A pancada atravessa a guarda mantida. Contra o Corte Carmesim e o eclipse, esquive ou saia da área. Igris também pode levantar a espada para defender cortes leves e esquivar de lado. Golpes fortes atravessam a guarda dele.

**Poderes.** Use E à distância para abrir uma trilha de fogo. O corte tem 18 m de alcance e tira 26 de vida. F crava nove lâminas no ponto onde Igris estava no começo da conjuração. O círculo de 2,65 m causa 58 de dano no total. O Corte Carmesim de Igris atinge a área marcada após 0,68 s de aviso. A marca fica no chão quando você se afasta. O raio é de 2,42 m e o dano é 32.

**Ruptura celeste.** Cada corte leve que atravessa a defesa concede uma carga. Os três losangos ao lado da barra indicam o total. O forte causa 34 de dano mais 10 por carga, até 64. Com os três losangos acesos, o golpe solta um anel e cortes cruzados. Sofrer dano custa uma carga e interrompe a sequência. O golpe forte gasta as cargas mesmo se errar.

**Eclipse.** Igris começa com 345 de vida. Ao chegar à metade, a névoa muda para violeta, rochas sobem e o cavaleiro pode atacar em círculo completo. Não adianta correr para as costas dele durante esse aviso. Afaste-se mais de 3,16 m ou use a esquiva. Cha tem 100 de vida.

## Movimento e destruição

No início, espere a aproximação da câmera para observar a respiração. Depois ande de lado com a mira travada, segure G e inverta a direção. Solte G e corra com Shift. Teste Espaço com A, D, W e sem direção. A animação de esquiva acompanha a direção escolhida. A corrida vira o corpo para a direção do deslocamento.

O controlador usa as capturas de movimento já convertidas em animations/mocap. Mistura os passos de frente e de lado nas diagonais. Na guarda em movimento, o tronco combina a defesa e o balanço da passada. A pausa de impacto varia de 31 a 103 ms conforme o golpe. A postura quebrada de Igris dura 1,65 s. Durante essa abertura ele se curva e não volta a correr. A colisão continua baseada em alcance, ângulo e área. Em giros rápidos ainda pode ocorrer deslizamento dos pés.

E, F, os golpes pesados e os poderes de Igris podem rachar o piso e partir objetos próximos. Para ver a destruição logo no início, pressione E sem mover a câmera. A arena mantém as marcas até o reinício. Há um limite de 128 fragmentos em voo. Os destroços são visuais e o piso continua transitável. O templo e as montanhas permanecem inteiros.

## Onde editar

A entrada está em scenes/ascent.tscn. O mundo da montanha e a carpa ficam em scripts/mountain_world.gd. Para mixagem, prioridades e variações, veja scripts/sound_stage.gd, scripts/audio_bank.gd e audio/LEIA-ME.txt.

| Arquivo | Conteúdo |
|---|---|
| `project.godot` | Ações, janela de 1280 × 720, Vulkan Forward+, MSAA 2× e limite de 90 FPS |
| `scenes/duel.tscn` e `scripts/duel.gd` | Duelo, câmera, início, pausa, câmera lenta, impacto e reinício |
| `scenes/fighter.tscn` e `scripts/fighter.gd` | CharacterBody3D, cápsula, estados, IA, vida, ataques, esquiva e troca de modelo. A tabela MOVES usa segundos, metros, dano e meio ângulo em graus |
| `scripts/stage.gd` | Pátio, telhado curvo, tambores, estandartes, árvores, névoa, montanhas, carpa, segunda fase, áudio sintetizado e efeitos de golpe |
| `scripts/spectacle.gd`, `scripts/edge.gd` | Poderes, luz, áudio, partículas e rastro que segue a ponta da lâmina |
| `scripts/ruins.gd`, `scripts/court.gdshader` | Estruturas destrutíveis, detritos e mapa de impactos no piso |
| `scripts/hud.gd` | Indicadores, comandos e telas de resultado |
| `scripts/danger.gdshader` | Setor de dano no chão. Recebe o mesmo alcance e abertura usados na checagem do golpe |
| `scripts/paint.gdshader` | Cor, luz de borda e tratamento das margens da textura das pranchas |
| `models/Cha.glb` e `models/Igris.glb` | Malha, UV, pele, esqueleto e 36 clipes por personagem |
| `tools/build_models.py` | Gerador dos dois GLBs com Python e NumPy. Só é necessário para reconstruir as malhas. Faça cópia de qualquer edição manual antes de executá-lo, pois regrava ambos os modelos |
| `tests/check.gd` e `tests/duel_test.gd` | Exercícios de movimento, golpes, câmera, dano, foco, mudança de fase, vitória, derrota e reinício |
| `export_presets.cfg` | Exportação Windows com dados incorporados ao executável |

## Direção visual e limites do protótipo

As duas pranchas contêm frente, perfil e costas com e sem peça externa. Mantive a leitura dessas vistas e usei o desenho como textura sobre volumes articulados. Os arquivos JPEG originais ficam em `tools`. A Godot pode extrair outras cópias em `models` na importação.

- **Cha** tem aproximadamente 1,70 m, cabelo loiro curto com franja, gola alta, corpete escuro, ombreiras assimétricas com penas claras e ouro, joelheiras recortadas, casaco vermelho aberto atrás e espada estreita. A câmera vê o fecho dourado nas costas e a fenda do casaco. De perfil, a linha do cabelo e a sobreposição de ombro, braço e abas precisam permanecer legíveis.
- **Igris** tem cerca de 2,20 m contando a pluma. Preservei o elmo fechado, olhos brancos, projeções nas têmporas, placas carmesim em V, ombros pontudos, espada larga, pluma longa e capa escura rasgada. A vista sem capa orienta a coluna de placas. A pluma se afasta para trás e a capa abre no movimento.
- **Decisões inventadas.** Espessura e curvatura entre as vistas, volume das juntas ocultas, perfil oposto, interior dos tecidos, encaixe das armas, distribuição dos ossos, trajetórias dos ataques e movimento dos tecidos. O pátio reproduz em geometria a composição da referência. Carpa, eclipse e rochas suspensas são acréscimos.
- **Limitações.** São modelos de protótipo com segmentos rígidos. Costuras e distorções podem aparecer nas laterais ou em torções fortes. A capa e a pluma têm animação por osso, sem simulação de tecido. A espada acompanha a mão, mas o dano usa distância e ângulo no instante do impacto. A colisão da arena usa um limite circular. Não há exploração do templo nem salvamento de progresso.

## Substituir um modelo

1. Abra o GLB em um editor 3D compatível com glTF, se desejar refiná-lo. Os modelos atuais foram gerados por Python e importados na Godot como Skeleton3D e AnimationPlayer. Cha usa 19 ossos e Igris 21. O Blender não foi usado.
2. Use metros, pés na origem, Y para cima e frente voltada a −Z. Mantenha os movimentos no lugar. O deslocamento vem do GDScript. As armas já acompanham o osso Blade. Train e Hem controlam o tecido. Plume e Tip controlam a pluma do elmo.
3. Confira a lista completa de clipes em `durations()` de `tools/build_models.py`. Repita idle, guard, run, as oito direções de STEPS e suas versões com o prefixo guard_. Inclua block, hit, death, as quatro esquivas e os ataques. Sincronize os contatos com MOVES em `fighter.gd`.
4. Salve o novo GLB com outro nome, ajuste o caminho em `change_skin()` e mantenha o AnimationPlayer como descendente do modelo. Para materiais próprios, retire o bloco que aplica `paint.gdshader` às malhas. Ele foi feito para as pranchas atuais. Ajuste a cápsula se a proporção mudar.
5. Rode com F5, verifique mãos, pés e ombros durante a esquiva e confira o alcance dos golpes dos dois lados.

## Validação

Com a Godot 4.6.3 disponível como `godot` no terminal, execute dentro da pasta do projeto.

```text
godot --headless --import
godot --headless --fixed-fps 60 --quit-after 240 --script res://tests/sound_test.gd
godot --headless --quit-after 500 --script res://tests/check.gd
godot --headless --fixed-fps 60 --quit-after 2100 --script res://tests/duel_test.gd
godot --headless --fixed-fps 60 --quit-after 550 --script res://tests/powers.gd
godot --headless --fixed-fps 60 --quit-after 550 --script res://tests/motion.gd
```

A captura do duelo usa comandos simulados na própria cena. O teste de jogabilidade não é uma medição sustentada de FPS. Se precisar reduzir o custo gráfico, desligue MSAA 3D e reduza a distância das sombras em `stage.gd`.
