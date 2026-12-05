# Recicla e Ganha

Versão web jogável publicada online, com ranking global guardado num servidor Supabase. O código original para iPhone também está neste repositório.

## Jogar

https://mtcraftoficial-design.github.io/recicla-e-ganha/

## O que inclui

- Interface minimalista, sem efeito vidro, com botões arredondados e suporte para ecrãs pequenos.
- Desafio diário: acertar cinco ecopontos seguidos. O progresso fica guardado neste navegador.
- Estatísticas pessoais de jogos, precisão e melhor sequência, guardadas neste dispositivo.
- Dica de reciclagem diária, com opção para partilhar.
- Música ambiente gerada no próprio navegador e efeitos sonoros, com controlo nas definições.
- Vibração nos acertos e erros em dispositivos e navegadores que a suportem; pode ser desligada.
- Modo escuro e ranking global através do Supabase.
- 23 resíduos para separar, incluindo pilhas, lâmpadas e óleo alimentar, com Pilhão, Ponto Electrão e Oleão.

As estatísticas e o desafio diário são locais a cada navegador. A pontuação enviada para o ranking continua a ser guardada no servidor.

## Ranking online

O site guarda as pontuações no servidor Supabase. Cada ronda envia apenas uma alcunha e a pontuação. A tabela `game_scores` é de submissão apenas: qualquer pessoa pode ver as pontuações e enviar uma nova, mas não editar ou apagar as entradas existentes.

O ficheiro `ranking-schema.sql` contém o esquema e as regras de acesso usados pelo site. A chave `publishable` em `config.js` é pública e própria para utilização no navegador; nunca coloques chaves secretas ou `service_role` no site.

## App iOS

`ReciclaEGanhaApp.swift` contém o código SwiftUI original, que usa Firebase Auth e Firestore. Para o abrir no Xcode, adiciona-o a um projeto iOS, configura os pacotes Firebase e adiciona o teu `GoogleService-Info.plist`. Esse ficheiro não está no repositório.
