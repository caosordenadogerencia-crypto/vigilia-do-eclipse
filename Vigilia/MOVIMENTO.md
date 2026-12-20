# Vigília do Eclipse • Passos e espada

## Capturas

Convertemos nove tomadas do Mixamo já presentes nos 110 FBX locais e ainda não usadas na versão anterior para essas ações. Não houve nova gravação em estúdio. As tomadas de Cha vêm da série Sword and Shield, com Idle (3), Run (2), Impact (3) e Block (2). As de Igris vêm da série Great Sword, com Idle (4), Run, Impact (3), Impact (4) e Blocking (2).

Os ataques mantêm as curvas de contato da mão direita. O braço esquerdo de Igris recebe uma pose independente que acompanha o balanço e a abertura de cada golpe e se afasta do punho direito quando necessário. O resultado é híbrido e depende de scripts/motion_polish.gd em execução. Para reproduzir a conversão, use tools/bake_mocap.gd na pasta local com os FBX originais. O ZIP inclui as bibliotecas convertidas.

## Validação

A 60 passos de física por segundo, medimos o deslocamento horizontal médio do tornozelo entre quadros consecutivos perto do solo, em linha reta. As amostras foram coletadas após a entrada em cada estado. O limite vertical foi 12,6 cm para Cha e 14,5 cm para Igris. Os movimentos de saída e chegada do pé também entram na métrica.

| Movimento | Cha antes e depois em mm | Igris antes e depois em mm |
|---|---|---|
| Caminhada | 37,0 → 7,0 | 22,5 → 5,0 |
| Corrida | 148,7 → 11,0 | 181,8 → 10,7 |
| Guarda | 23,5 → 3,9 | 17,1 → 3,1 |

A base desta comparação já inclui as novas capturas, antes da correção de apoio. Na escada medimos apenas o intervalo de apoio. O deslizamento médio foi 1,2 e 1,6 mm por quadro em dois trechos, com erro vertical médio de 7 e 12 mm. Curvas fechadas, colisões e transições rápidas ainda podem apresentar deslizamento. A técnica mantém os pés apoiados na locomoção e libera a pose original durante ataques e esquivas.

A câmera acompanha a direção do impacto, recua e retorna. Há uma breve desaceleração no golpe final. No caminho, o enquadramento aproxima assim que Cha começa a andar.

Os onze testes de regressão passaram. A checagem de empunhadura em tests/one_hand.gd verifica separação superior a 20 cm entre os punhos nas 14 ações amostradas. Isso não garante ausência de interseção da malha em todas as transições.
