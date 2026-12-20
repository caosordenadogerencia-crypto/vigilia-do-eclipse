# Vigília do Eclipse | 6.3 Astra

Execute Vigilia.exe na pasta superior ou importe project.godot na Godot 4.6.3 e use F5. Iniciar jornada percorre a montanha. Duelo direto leva à arena. Use M durante o duelo para voltar ao menu. Na GTX 1650, comece com Alto e 1080p. As opções duram a sessão. A resolução limita o desenho 3D ao tamanho da janela ou da tela. FSR 2 é opcional em Forward+ no PC. Web usa Compatibility.

## Mudanças para conferir

- P0 • paint.gdshader recebe sombras com luz em faixas e realça metal por cor. No impacto, os lutadores param por 35 a 95 ms enquanto câmera, tecido e partículas continuam. camera_guard.gd usa obstáculos simplificados. Ao despertar, Igris usa a animação de great sword power up.fbx, adaptada pelo tools/bake_mocap.gd para a biblioteca igris.res.
- P1 • Ataques frontais simultâneos em alcance podem cruzar as lâminas sem dano. Teste três bloqueios seguidos contra a defesa de Igris. Confira a mudança de ângulo e a janela Q após o despertar. A corrida de Cha tem frenagem na inversão. O tecido usa aproximações nas coxas e pode atravessar a armadura em poses extremas.
- P2 • title.gd e options.gd controlam o menu na montanha, imagem, sensibilidade e mixagem. O HUD mostra dano recente e recargas de E e F. Peças repetidas da subida usam MultiMesh.
- P3 • Confira a transição musical na entrada do templo, a redução temporária durante despertar, defesa perfeita e QTE e a diferença de passos entre pedra e mármore. Foram reutilizadas as vozes existentes.

## Validação e distribuição

Passaram os 11 testes anteriores e tests/astra_test.gd. Para repetir o novo teste, execute godot --headless --fixed-fps 60 --path . --script res://tests/astra_test.gd na raiz do projeto. Capturas em Vulkan e OpenGL na GTX 1650. Chrome local chegou ao menu WebGL2 em uma thread. O áudio do navegador depende do primeiro gesto. Falta medir FPS sustentado em 4K e no itch.io e validar uma partida completa no navegador. A exportação local registrou falha na leitura de certificados raiz do Windows, com saída 0 para os dois formatos.

Vigilia-itch-web.zip contém index.html na raiz. Publique como HTML no itch.io, sem exigir SharedArrayBuffer. Vigilia-Godot.zip inclui bibliotecas prontas para jogar. Os FBX brutos permanecem no projeto local e são necessários para refazer a conversão. Cópia anterior em Backups/Pre-Astra63.
