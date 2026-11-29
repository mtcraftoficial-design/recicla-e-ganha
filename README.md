# Recicla e Ganha

Versão web jogável publicada online, com ranking global guardado num servidor Supabase. O código original para iPhone também está neste repositório.

## Jogar

[Abre o Recicla e Ganha](https://mtcraftoficial-design.github.io/recicla-e-ganha/)

## Ranking online

O site guarda as pontuações no servidor Supabase. Cada ronda envia apenas uma alcunha e a pontuação. A tabela `game_scores` é de submissão apenas: qualquer pessoa pode ver as pontuações e enviar uma nova, mas não editar ou apagar as entradas existentes.

O ficheiro `ranking-schema.sql` contém o esquema e as regras de acesso usados pelo site. A chave `publishable` em `config.js` é pública e própria para utilização no navegador; nunca coloques chaves secretas ou `service_role` no site.

## App iOS

`ReciclaEGanhaApp.swift` contém o código SwiftUI original, que usa Firebase Auth e Firestore. Para o abrir no Xcode, adiciona-o a um projeto iOS, configura os pacotes Firebase e adiciona o teu `GoogleService-Info.plist`. Esse ficheiro não está no repositório.
