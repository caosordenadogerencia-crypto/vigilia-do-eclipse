# Vigília do Eclipse • Som e contato

Base local do Antigravity de 19/12/2026 às 19h05. Mantidos a montanha, o templo, os modelos, as capturas já convertidas e os combos. Consulte LEIA-ME.md para os comandos.

## O que ouvir

1. Na montanha, caminhe, corra e use Q. F6 silencia o ambiente sem cortar os passos ou a carpa. Pressione Enter.
2. No templo, ataque longe e perto. A passagem da lâmina começa antes do quadro do golpe. O impacto depende de dano real. Guarda e aparo têm sons próprios.
3. Toque G ao final da preparação de Igris. Use J para responder com o Corte Fantasma. Compare o toque metálico com o som da esquiva perfeita.
4. Encadeie K três vezes para ouvir os raios crescerem. A camada de destroços só aparece quando alguma estrutura desaba. Pressione P para conferir o volume e F7/F8 para ajustar.

## Verificação

Dez roteiros na Godot, incluindo tests/sound_test.gd. A prévia de 19 segundos usa entradas simuladas e captura em tempo fixo na GTX 1650. Não é uma medição de FPS em tempo real.

O teste de contato compara a distância estimada entre o segmento da lâmina e a cápsula de um alvo parado no quadro do dano. Foram 17 golpes em três distâncias iniciais de 1,45, 1,80 e 2,10 m, acrescidas de 1,70 m nas duas investidas. Com 5 cm de tolerância, a versão anterior obteve 6, 9 e 8 casos por distância e a revisão obteve 17, 17 e 17. O teste não cobre alvos em movimento, todos os ângulos nem colisões entre quadros.

O ZIP do projeto inclui os modelos e as animações convertidas. As pastas de origem dos FBX permanecem no projeto local e no backup. Elas só são necessárias para refazer a conversão.
