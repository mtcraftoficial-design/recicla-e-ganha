import SwiftUI
import UIKit
import FirebaseAuth
import FirebaseFirestore

// MARK: - HAPTICS

enum Haptics {

    static func button() {
        guard vibrationEnabled else { return }

        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred(intensity: 0.85)
    }

    static func success() {
        guard vibrationEnabled else { return }

        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
    }

    static func error() {
        guard vibrationEnabled else { return }

        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.error)
    }

    static func warning() {
        guard vibrationEnabled else { return }

        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.warning)
    }

    private static var vibrationEnabled: Bool {
        if let value = UserDefaults.standard.object(
            forKey: "vibrationEnabled"
        ) as? Bool {
            return value
        }

        return true
    }
}

// MARK: - FIREBASE RANKING

final class FirebaseRankingService {

    static let shared = FirebaseRankingService()

    private let db = Firestore.firestore()

    private init() {}

    func saveScore(
        name: String,
        score: Int
    ) {

        Auth.auth().signInAnonymously { [weak self] result, error in

            guard let self = self,
                  let user = result?.user,
                  error == nil else {

                print(
                    "Erro no login Firebase:",
                    error?.localizedDescription ?? "desconhecido"
                )

                return
            }

            let playerRef = self.db
                .collection("players")
                .document(user.uid)

            playerRef.getDocument { document, error in

                if let error = error {
                    print(
                        "Erro ao procurar jogador:",
                        error.localizedDescription
                    )
                    return
                }

                let oldScore =
                    document?.data()?["score"] as? Int ?? 0

                // Só guarda se for uma pontuação melhor
                guard score > oldScore else {
                    return
                }

                playerRef.setData(
                    [
                        "name": name,
                        "score": score,
                        "updatedAt": FieldValue.serverTimestamp()
                    ],
                    merge: true
                ) { error in

                    if let error = error {

                        print(
                            "Erro ao guardar pontuação:",
                            error.localizedDescription
                        )

                    } else {

                        print(
                            "Pontuação guardada:",
                            score
                        )
                    }
                }
            }
        }
    }

    func getRanking(
        completion: @escaping (
            [(name: String, score: Int)]
        ) -> Void
    ) {

        db.collection("players")
            .order(by: "score", descending: true)
            .limit(to: 50)
            .getDocuments { snapshot, error in

                if let error = error {

                    print(
                        "Erro ao carregar ranking:",
                        error.localizedDescription
                    )

                    completion([])
                    return
                }

                let players =
                    snapshot?.documents.compactMap {
                        document -> (String, Int)? in

                        let data = document.data()

                        let name =
                            data["name"] as? String
                            ?? "Jogador"

                        let score =
                            data["score"] as? Int
                            ?? 0

                        return (name, score)

                    } ?? []

                completion(players)
            }
    }
}

// MARK: - CATEGORIAS

enum RecyclingCategory: String, CaseIterable, Identifiable {

    case yellow = "Amarelo"
    case blue = "Azul"
    case green = "Verde"
    case brown = "Castanho"
    case grey = "Indiferenciado"

    var id: String {
        rawValue
    }

    var emoji: String {

        switch self {

        case .yellow:
            return "🟡"

        case .blue:
            return "🔵"

        case .green:
            return "🟢"

        case .brown:
            return "🟤"

        case .grey:
            return "⚫️"
        }
    }

    var color: Color {

        switch self {

        case .yellow:
            return .yellow

        case .blue:
            return .blue

        case .green:
            return .green

        case .brown:
            return .brown

        case .grey:
            return .gray
        }
    }

    var explanation: String {

        switch self {

        case .yellow:
            return "Plástico, metal e embalagens"

        case .blue:
            return "Papel e cartão"

        case .green:
            return "Vidro"

        case .brown:
            return "Resíduos orgânicos"

        case .grey:
            return "Resíduos indiferenciados"
        }
    }
}

// MARK: - OBJETO

struct RecyclingItem: Identifiable {

    let id = UUID()

    let name: String
    let emoji: String
    let category: RecyclingCategory
}

// MARK: - OBJETOS

let recyclingItems: [RecyclingItem] = [

    RecyclingItem(
        name: "Garrafa de plástico",
        emoji: "🧴",
        category: .yellow
    ),

    RecyclingItem(
        name: "Lata",
        emoji: "🥫",
        category: .yellow
    ),

    RecyclingItem(
        name: "Pacote de sumo",
        emoji: "🧃",
        category: .yellow
    ),

    RecyclingItem(
        name: "Garrafa de vidro",
        emoji: "🍾",
        category: .green
    ),

    RecyclingItem(
        name: "Frasco de vidro",
        emoji: "🫙",
        category: .green
    ),

    RecyclingItem(
        name: "Jornal",
        emoji: "📰",
        category: .blue
    ),

    RecyclingItem(
        name: "Caixa de cartão",
        emoji: "📦",
        category: .blue
    ),

    RecyclingItem(
        name: "Folha de papel",
        emoji: "📄",
        category: .blue
    ),

    RecyclingItem(
        name: "Casca de banana",
        emoji: "🍌",
        category: .brown
    ),

    RecyclingItem(
        name: "Maçã",
        emoji: "🍎",
        category: .brown
    ),

    RecyclingItem(
        name: "Restos de comida",
        emoji: "🍽️",
        category: .brown
    ),

    RecyclingItem(
        name: "Guardanapo sujo",
        emoji: "🧻",
        category: .grey
    ),

    RecyclingItem(
        name: "Objeto não reciclável",
        emoji: "🗑️",
        category: .grey
    )
]

// MARK: - ECRÃS

enum AppScreen {

    case menu
    case game
    case howToPlay
    case ranking
    case settings
}

// MARK: - CONTENT VIEW

struct ContentView: View {

    @AppStorage("bestScore")
    private var bestScore = 0

    @AppStorage("darkMode")
    private var darkMode = false

    @State
    private var screen: AppScreen = .menu

    var body: some View {

        ZStack {

            LinearGradient(
                colors: darkMode
                ? [
                    .black,
                    .blue.opacity(0.15),
                    .black
                ]
                : [
                    Color(.systemBackground),
                    .blue.opacity(0.06),
                    Color(.systemBackground)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            switch screen {

            case .menu:

                MenuView(
                    bestScore: bestScore,
                    darkMode: $darkMode,

                    onPlay: {
                        Haptics.button()
                        screen = .game
                    },

                    onHowToPlay: {
                        Haptics.button()
                        screen = .howToPlay
                    },

                    onRanking: {
                        Haptics.button()
                        screen = .ranking
                    },

                    onSettings: {
                        Haptics.button()
                        screen = .settings
                    }
                )

            case .game:

                GameView(
                    bestScore: $bestScore,

                    onFinish: {
                        Haptics.button()
                        screen = .menu
                    }
                )

            case .howToPlay:

                HowToPlayView {

                    Haptics.button()
                    screen = .menu
                }

            case .ranking:

                RankingView(
                    bestScore: bestScore,

                    onBack: {
                        Haptics.button()
                        screen = .menu
                    }
                )

            case .settings:

                SettingsView {

                    Haptics.button()
                    screen = .menu
                }
            }
        }
        .preferredColorScheme(
            darkMode ? .dark : .light
        )
    }
}

// MARK: - MENU

struct MenuView: View {

    let bestScore: Int

    @Binding
    var darkMode: Bool

    let onPlay: () -> Void
    let onHowToPlay: () -> Void
    let onRanking: () -> Void
    let onSettings: () -> Void

    var body: some View {

        ScrollView {

            VStack(spacing: 22) {

                Spacer(minLength: 30)

                Image(
                    systemName:
                        "arrow.triangle.2.circlepath"
                )
                .font(
                    .system(
                        size: 60,
                        weight: .bold
                    )
                )
                .foregroundStyle(.green)

                Text("Recicla & Ganha")
                    .font(
                        .system(
                            size: 36,
                            weight: .bold,
                            design: .rounded
                        )
                    )

                Text("Reciclar nunca foi tão divertido.")
                    .font(.headline)
                    .foregroundStyle(.secondary)

                VStack(spacing: 6) {

                    Text("MELHOR PONTUAÇÃO")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)

                    Text("\(bestScore)")
                        .font(
                            .system(
                                size: 44,
                                weight: .bold,
                                design: .rounded
                            )
                        )
                        .foregroundStyle(.green)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .glassCard()

                Button(action: onPlay) {

                    Label(
                        "JOGAR",
                        systemImage: "play.fill"
                    )
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                }
                .buttonStyle(.glassProminent)
                .tint(.green)

                Button(action: onRanking) {

                    Label(
                        "RAM KING",
                        systemImage: "trophy.fill"
                    )
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.glass)

                Button(action: onHowToPlay) {

                    Label(
                        "Como jogar",
                        systemImage: "questionmark.circle"
                    )
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.glass)

                Button(action: onSettings) {

                    Label(
                        "Definições",
                        systemImage: "gearshape.fill"
                    )
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.glass)

                Toggle(
                    isOn: $darkMode
                ) {

                    Label(
                        "Modo escuro",
                        systemImage:
                            darkMode
                            ? "moon.fill"
                            : "sun.max.fill"
                    )
                }
                .padding()
                .glassCard()
                .onChange(of: darkMode) {
                    Haptics.button()
                }

                Text("Versão 2.0")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer(minLength: 30)
            }
            .padding(22)
        }
    }
}

// MARK: - DEFINIÇÕES

struct SettingsView: View {

    let onBack: () -> Void

    @AppStorage("darkMode")
    private var darkMode = false

    @AppStorage("soundEnabled")
    private var soundEnabled = true

    @AppStorage("vibrationEnabled")
    private var vibrationEnabled = true

    @State
    private var showingCredits = false

    var body: some View {

        ScrollView {

            VStack(spacing: 18) {

                HStack {

                    Button(action: onBack) {

                        Image(systemName: "chevron.left")
                            .font(.headline.bold())
                            .frame(
                                width: 42,
                                height: 42
                            )
                    }
                    .buttonStyle(.glass)

                    Spacer()

                    Text("Definições")
                        .font(.largeTitle.bold())

                    Spacer()

                    Color.clear
                        .frame(
                            width: 42,
                            height: 42
                        )
                }

                VStack(
                    alignment: .leading,
                    spacing: 15
                ) {

                    Text("APARÊNCIA")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)

                    Toggle(
                        isOn: $darkMode
                    ) {

                        Label(
                            "Modo escuro",
                            systemImage:
                                darkMode
                                ? "moon.fill"
                                : "sun.max.fill"
                        )
                    }
                    .onChange(of: darkMode) {
                        Haptics.button()
                    }
                }
                .padding()
                .glassCard()

                VStack(
                    alignment: .leading,
                    spacing: 15
                ) {

                    Text("JOGO")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)

                    Toggle(
                        isOn: $soundEnabled
                    ) {

                        Label(
                            "Sons",
                            systemImage:
                                "speaker.wave.2.fill"
                        )
                    }
                    .onChange(of: soundEnabled) {
                        Haptics.button()
                    }

                    Divider()

                    Toggle(
                        isOn: $vibrationEnabled
                    ) {

                        Label(
                            "Vibração",
                            systemImage:
                                "iphone.radiowaves.left.and.right"
                        )
                    }
                    .onChange(of: vibrationEnabled) {

                        if vibrationEnabled {
                            Haptics.button()
                        }
                    }
                }
                .padding()
                .glassCard()

                VStack(
                    alignment: .leading,
                    spacing: 8
                ) {

                    Text("SOBRE")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)

                    Button {

                        Haptics.button()
                        showingCredits = true

                    } label: {

                        HStack {

                            Label(
                                "Créditos",
                                systemImage:
                                    "person.2.fill"
                            )

                            Spacer()

                            Image(
                                systemName:
                                    "chevron.right"
                            )
                            .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                }
                .padding()
                .glassCard()

                Text("Recicla & Ganha • Versão 2.0")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer(minLength: 20)
            }
            .padding(20)
        }
        .sheet(isPresented: $showingCredits) {
            CreditsView()
        }
    }
}

// MARK: - CRÉDITOS

struct CreditsView: View {

    var body: some View {

        NavigationStack {

            ScrollView {

                VStack(spacing: 25) {

                    Spacer(minLength: 20)

                    Image(
                        systemName:
                            "arrow.triangle.2.circlepath"
                    )
                    .font(.system(size: 65))
                    .foregroundStyle(.green)

                    Text("Recicla & Ganha")
                        .font(.largeTitle.bold())

                    Text("Projeto P.P.")
                        .font(.title3)
                        .foregroundStyle(.secondary)

                    Divider()

                    VStack(spacing: 10) {

                        Text("DESENVOLVIDO POR")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)

                        Text("Miguel Silva")
                            .font(.title3.bold())

                        Text("Tomás Marques")
                            .font(.title3.bold())
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .glassCard()

                    VStack(spacing: 8) {

                        Image(
                            systemName:
                                "graduationcap.fill"
                        )
                        .font(.title)
                        .foregroundStyle(.blue)

                        Text("Escola de Rebordosa")
                            .font(.headline)

                        Text("Projeto P.P. • 2026")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .glassCard()

                    Text("Reciclar hoje. Melhorar o amanhã. ♻️")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    Spacer(minLength: 30)
                }
                .padding(25)
            }
            .navigationTitle("Créditos")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - JOGO

struct GameView: View {

    @Binding
    var bestScore: Int

    let onFinish: () -> Void

    @State
    private var currentItem =
        recyclingItems.randomElement()!

    @State
    private var score = 0

    @State
    private var lives = 3

    @State
    private var timeLeft = 60

    @State
    private var combo = 0

    @State
    private var message = ""

    @State
    private var messageColor: Color = .green

    @State
    private var isGameOver = false

    @State
    private var timer: Timer?

    var body: some View {

        ZStack {

            ScrollView {

                VStack(spacing: 18) {

                    HStack {

                        Button {

                            Haptics.button()
                            timer?.invalidate()
                            onFinish()

                        } label: {

                            Image(systemName: "xmark")
                                .font(.headline.bold())
                                .frame(
                                    width: 42,
                                    height: 42
                                )
                        }
                        .buttonStyle(.glass)

                        Spacer()

                        VStack(spacing: 2) {

                            Text("RAM KING")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)

                            Text("\(score)")
                                .font(.title2.bold())
                        }

                        Spacer()

                        Text("❤️ \(lives)")
                            .font(.headline.bold())
                    }

                    VStack(spacing: 7) {

                        HStack {

                            Text("Tempo")
                                .font(.caption.bold())

                            Spacer()

                            Text("\(timeLeft)s")
                                .font(.caption.bold())
                        }

                        ProgressView(
                            value: Double(timeLeft),
                            total: 60
                        )
                        .tint(
                            timeLeft <= 10
                            ? .red
                            : .green
                        )
                    }
                    .padding()
                    .glassCard()

                    if combo >= 2 {

                        Text("🔥 COMBO x\(combo)")
                            .font(.headline.bold())
                            .foregroundStyle(.orange)
                    }

                    VStack(spacing: 12) {

                        Text("PARA ONDE VAI?")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)

                        Text(currentItem.emoji)
                            .font(.system(size: 90))

                        Text(currentItem.name)
                            .font(.title2.bold())

                        Text("Escolhe o ecoponto correto")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 25)
                    .glassCard()

                    VStack(spacing: 12) {

                        ForEach(
                            RecyclingCategory.allCases
                        ) { category in

                            RecyclingBinView(
                                category: category
                            ) {
                                checkAnswer(category)
                            }
                        }
                    }

                    if !message.isEmpty {

                        Text(message)
                            .font(.headline.bold())
                            .foregroundStyle(messageColor)
                    }
                }
                .padding(18)
            }

            if isGameOver {

                GameOverView(
                    score: score,
                    bestScore: bestScore,

                    playAgain: {

                        Haptics.button()
                        startNewGame()
                    },

                    exit: {

                        Haptics.button()
                        timer?.invalidate()
                        onFinish()
                    }
                )
            }
        }
        .onAppear {
            startNewGame()
        }
        .onDisappear {
            timer?.invalidate()
        }
    }

    private func checkAnswer(
        _ category: RecyclingCategory
    ) {

        guard !isGameOver else {
            return
        }

        if category == currentItem.category {

            Haptics.success()

            combo += 1

            let points =
                100 + ((combo - 1) * 25)

            score += points

            if score > bestScore {
                bestScore = score
            }

            message = "+\(points) ✓"
            messageColor = .green

            if lives < 3 && combo % 5 == 0 {
                lives += 1
            }

            nextItem()

        } else {

            Haptics.error()

            lives -= 1
            combo = 0

            message =
                "Errado! Era \(currentItem.category.rawValue)"

            messageColor = .red

            if lives <= 0 {
                endGame()
            }
        }
    }

    private func nextItem() {

        var next =
            recyclingItems.randomElement()!

        while next.name == currentItem.name {

            next =
                recyclingItems.randomElement()!
        }

        withAnimation(.spring) {
            currentItem = next
        }
    }

    private func startNewGame() {

        timer?.invalidate()

        score = 0
        lives = 3
        timeLeft = 60
        combo = 0
        message = ""
        isGameOver = false

        currentItem =
            recyclingItems.randomElement()!

        timer = Timer.scheduledTimer(
            withTimeInterval: 1,
            repeats: true
        ) { _ in

            if timeLeft > 0 {

                timeLeft -= 1

            } else {

                endGame()
            }
        }
    }

    private func endGame() {

        timer?.invalidate()

        let name =
            UserDefaults.standard.string(
                forKey: "playerName"
            ) ?? "Jogador"

        FirebaseRankingService.shared.saveScore(
            name: name.isEmpty ? "Jogador" : name,
            score: score
        )

        Haptics.warning()

        withAnimation(.spring) {
            isGameOver = true
        }
    }
}

// MARK: - ECOPONTO

struct RecyclingBinView: View {

    let category: RecyclingCategory
    let action: () -> Void

    var body: some View {

        Button {

            Haptics.button()
            action()

        } label: {

            HStack(spacing: 15) {

                Text(category.emoji)
                    .font(.title)

                VStack(
                    alignment: .leading,
                    spacing: 3
                ) {

                    Text(category.rawValue)
                        .font(.headline.bold())

                    Text(category.explanation)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(
                    systemName:
                        "arrow.right.circle.fill"
                )
                .font(.title3)
                .foregroundStyle(category.color)
            }
            .padding()
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
    }
}

// MARK: - FIM DE JOGO

struct GameOverView: View {

    let score: Int
    let bestScore: Int

    let playAgain: () -> Void
    let exit: () -> Void

    var body: some View {

        ZStack {

            Color.black
                .opacity(0.45)
                .ignoresSafeArea()

            VStack(spacing: 18) {

                Image(systemName: "trophy.fill")
                    .font(.system(size: 50))
                    .foregroundStyle(.yellow)

                Text("Fim do jogo")
                    .font(.largeTitle.bold())

                Text("Pontuação")
                    .foregroundStyle(.secondary)

                Text("\(score)")
                    .font(
                        .system(
                            size: 55,
                            weight: .bold,
                            design: .rounded
                        )
                    )
                    .foregroundStyle(.green)

                if score >= bestScore && score > 0 {

                    Text("🏆 NOVO RECORDE!")
                        .font(.headline.bold())
                        .foregroundStyle(.orange)
                }

                Button(action: playAgain) {

                    Text("Jogar novamente")
                        .font(.headline.bold())
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.glassProminent)
                .tint(.green)

                Button(
                    "Voltar ao menu",
                    action: exit
                )
                .buttonStyle(.glass)
            }
            .padding(25)
            .frame(maxWidth: 350)
            .glassCard()
            .padding(25)
        }
    }
}

// MARK: - COMO JOGAR

struct HowToPlayView: View {

    let back: () -> Void

    var body: some View {

        ScrollView {

            VStack(
                alignment: .leading,
                spacing: 20
            ) {

                HStack {

                    Button {

                        Haptics.button()
                        back()

                    } label: {

                        Image(
                            systemName:
                                "chevron.left"
                        )
                    }
                    .buttonStyle(.glass)

                    Text("Como jogar")
                        .font(.largeTitle.bold())

                    Spacer()
                }

                InfoCard(
                    emoji: "🟡",
                    title: "Amarelo",
                    text:
                        "Plástico, metal e embalagens."
                )

                InfoCard(
                    emoji: "🔵",
                    title: "Azul",
                    text:
                        "Papel e cartão."
                )

                InfoCard(
                    emoji: "🟢",
                    title: "Verde",
                    text:
                        "Garrafas e frascos de vidro."
                )

                InfoCard(
                    emoji: "🟤",
                    title: "Castanho",
                    text:
                        "Resíduos orgânicos."
                )

                InfoCard(
                    emoji: "⚫️",
                    title: "Indiferenciado",
                    text:
                        "Resíduos que não pertencem aos outros ecopontos."
                )

                VStack(
                    alignment: .leading,
                    spacing: 8
                ) {

                    Text("🎮 Objetivo")
                        .font(.title3.bold())

                    Text(
                        "Coloca cada objeto no ecoponto correto antes que o tempo termine. Quanto mais acertos seguidos fizeres, maior será o teu combo."
                    )
                    .foregroundStyle(.secondary)
                }
                .padding()
                .glassCard()
            }
            .padding(20)
        }
    }
}

// MARK: - INFO CARD

struct InfoCard: View {

    let emoji: String
    let title: String
    let text: String

    var body: some View {

        HStack(spacing: 15) {

            Text(emoji)
                .font(.largeTitle)

            VStack(
                alignment: .leading,
                spacing: 4
            ) {

                Text(title)
                    .font(.headline.bold())

                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding()
        .glassCard()
    }
}

// MARK: - RANKING

struct RankingView: View {

    let bestScore: Int
    let onBack: () -> Void

    @AppStorage("playerName")
    private var playerName = ""

    @State
    private var players: [(name: String, score: Int)] = []

    @State
    private var isLoading = true

    @State
    private var nameInput = ""

    @State
    private var showingNameEditor = false

    var body: some View {

        VStack(spacing: 18) {

            HStack {

                Button {

                    Haptics.button()
                    onBack()

                } label: {

                    Image(systemName: "chevron.left")
                        .font(.headline.bold())
                        .frame(
                            width: 42,
                            height: 42
                        )
                }
                .buttonStyle(.glass)

                Spacer()

                Text("RAM KING")
                    .font(.largeTitle.bold())

                Spacer()

                Image(systemName: "trophy.fill")
                    .foregroundStyle(.yellow)
            }

            // NOME DO JOGADOR

            Button {

                Haptics.button()

                nameInput = playerName
                showingNameEditor = true

            } label: {

                HStack {

                    Image(systemName: "person.fill")

                    VStack(
                        alignment: .leading,
                        spacing: 3
                    ) {

                        Text(
                            playerName.isEmpty
                            ? "Definir nome"
                            : playerName
                        )
                        .font(.headline.bold())

                        Text(
                            "Toca para alterar o teu nome"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "pencil")
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .buttonStyle(.glass)

            // MELHOR RESULTADO

            VStack(spacing: 8) {

                Text("O teu melhor resultado")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text("\(bestScore)")
                    .font(
                        .system(
                            size: 48,
                            weight: .bold,
                            design: .rounded
                        )
                    )
                    .foregroundStyle(.green)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .glassCard()

            // RANKING GLOBAL

            VStack(
                alignment: .leading,
                spacing: 12
            ) {

                HStack {

                    Text("🌍 RANKING GLOBAL")
                        .font(.headline.bold())

                    Spacer()

                    Button {

                        Haptics.button()
                        loadRanking()

                    } label: {

                        Image(
                            systemName:
                                "arrow.clockwise"
                        )
                    }
                    .buttonStyle(.glass)
                }

                if isLoading {

                    VStack(spacing: 10) {

                        ProgressView()

                        Text("A carregar ranking...")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(
                        maxWidth: .infinity,
                        minHeight: 150
                    )

                } else if players.isEmpty {

                    VStack(spacing: 10) {

                        Image(
                            systemName: "trophy"
                        )
                        .font(.system(size: 35))
                        .foregroundStyle(.yellow)

                        Text(
                            "Ainda não existem jogadores."
                        )

                        Text(
                            "Sê o primeiro RAM KING!"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .frame(
                        maxWidth: .infinity,
                        minHeight: 150
                    )

                } else {

                    ScrollView {

                        VStack(spacing: 8) {

                            ForEach(
                                Array(
                                    players.enumerated()
                                ),
                                id: \.offset
                            ) { index, player in

                                HStack(spacing: 12) {

                                    Text("\(index + 1)")
                                        .font(.headline.bold())
                                        .frame(width: 35)

                                    if index == 0 {

                                        Text("🥇")

                                    } else if index == 1 {

                                        Text("🥈")

                                    } else if index == 2 {

                                        Text("🥉")

                                    } else {

                                        Text("🏆")
                                    }

                                    Text(player.name)
                                        .font(.headline)

                                    Spacer()

                                    Text("\(player.score)")
                                        .font(
                                            .headline.bold()
                                        )
                                        .foregroundStyle(.green)
                                }
                                .padding(.vertical, 8)
                            }
                        }
                    }
                    .frame(maxHeight: 300)
                }
            }
            .padding()
            .glassCard()

            Spacer()
        }
        .padding(20)
        .onAppear {
            loadRanking()
        }
        .alert(
            "Nome do jogador",
            isPresented: $showingNameEditor
        ) {

            TextField(
                "Nome",
                text: $nameInput
            )

            Button("Guardar") {

                let cleanedName =
                    nameInput.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    )

                if !cleanedName.isEmpty {

                    playerName =
                        String(
                            cleanedName.prefix(20)
                        )

                    Haptics.success()
                }
            }

            Button(
                "Cancelar",
                role: .cancel
            ) {}

        } message: {

            Text(
                "Escolhe o nome que vai aparecer no ranking."
            )
        }
    }

    private func loadRanking() {

        isLoading = true

        FirebaseRankingService.shared.getRanking {
            result in

            DispatchQueue.main.async {

                players = result
                isLoading = false
            }
        }
    }
}

// MARK: - GLASS CARD

extension View {

    @ViewBuilder
    func glassCard() -> some View {

        if #available(iOS 26.0, *) {

            self.glassEffect(
                .regular,
                in: RoundedRectangle(
                    cornerRadius: 24,
                    style: .continuous
                )
            )

        } else {

            self
                .background(.ultraThinMaterial)
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 24,
                        style: .continuous
                    )
                )
        }
    }
}

// MARK: - PREVIEW

#Preview {
    ContentView()
}