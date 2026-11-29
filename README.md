# Recicla e Ganha

Jogo para iPhone feito com SwiftUI, com categorias de reciclagem, pontuação, efeitos táteis e ranking online através do Firebase Firestore.

## Código

- `ReciclaEGanhaApp.swift` — implementação da app e do ranking.

## Abrir no Xcode

Este repositório contém o código Swift. Para o executar, adiciona o ficheiro a um projeto iOS no Xcode e configura o Firebase:

1. Adiciona os pacotes `FirebaseAuth` e `FirebaseFirestore` através do Swift Package Manager.
2. Regista a app iOS no Firebase e adiciona o `GoogleService-Info.plist` ao target da app. Esse ficheiro não está neste repositório.
3. Ativa o início de sessão anónimo no Firebase Authentication.
4. Cria a coleção `players` no Firestore e configura regras de acesso antes de usar o ranking.

Não coloques credenciais privadas nem chaves de administrador neste repositório.
